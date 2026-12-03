#include "IdeaRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>
#include <QUuid>

namespace {
const QStringList ideaFields{QStringLiteral("project_id"), QStringLiteral("title"),
    QStringLiteral("content"), QStringLiteral("type_code"), QStringLiteral("status_code")};
}

IdeaRepository::IdeaRepository(SqliteConnection &connection) : m_connection(connection) {}

QVector<QVariantMap> IdeaRepository::ideas(const QString &project_id, bool include_archived)
{
    if (project_id.isEmpty())
        return m_connection.query(QStringLiteral("SELECT * FROM ideas %1 "
                                                "ORDER BY updated_at_ms DESC, id")
                                      .arg(include_archived ? QString() : QStringLiteral("WHERE is_archive=0")));
    return m_connection.query(QStringLiteral("SELECT * FROM ideas WHERE project_id=? %1 "
                                             "ORDER BY updated_at_ms DESC, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap IdeaRepository::idea(const QString &idea_id)
{ return m_connection.one(QStringLiteral("ideas"), idea_id); }
QString IdeaRepository::createIdea(const QVariantMap &fields)
{ return m_connection.create(QStringLiteral("ideas"), fields, ideaFields,
                             {QStringLiteral("title")}); }
bool IdeaRepository::updateIdea(const QString &idea_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("ideas"), idea_id, changes, ideaFields); }
bool IdeaRepository::setIdeaArchived(const QString &idea_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("ideas"), idea_id, archived); }

QVector<QVariantMap> IdeaRepository::tags(const QString &idea_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM idea_tags WHERE idea_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {idea_id});
}
QVector<QVariantMap> IdeaRepository::usages(const QString &idea_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM idea_usages WHERE idea_id=? %1 "
                                             "ORDER BY used_at_ms DESC, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {idea_id});
}

bool IdeaRepository::setTags(const QString &idea_id, const QStringList &new_tags)
{
    if (idea(idea_id).isEmpty()) return false;
    QSet<QString> desired;
    QStringList normalized;
    for (const QString &value : new_tags) {
        const QString tag = value.trimmed();
        if (tag.isEmpty() || desired.contains(tag)) continue;
        desired.insert(tag);
        normalized.append(tag);
    }
    const auto existing = tags(idea_id, true);
    if (!m_connection.begin()) return false;
    for (const auto &row : existing) {
        if (desired.contains(row.value(QStringLiteral("tag")).toString())) continue;
        if (!m_connection.execute(QStringLiteral("DELETE FROM idea_tags WHERE idea_id=? AND tag=?"),
                                  {idea_id, row.value(QStringLiteral("tag"))})) {
            m_connection.rollback(); return false;
        }
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < normalized.size(); ++i) {
        const QString tag = normalized.at(i);
        QVariantMap old;
        for (const auto &row : existing)
            if (row.value(QStringLiteral("tag")).toString() == tag) { old = row; break; }
        if (old.isEmpty()) {
            if (!m_connection.execute(QStringLiteral("INSERT INTO idea_tags "
                "(idea_id,sort_order,tag,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?)"),
                {idea_id, i, tag, now, now})) { m_connection.rollback(); return false; }
        } else if (old.value(QStringLiteral("sort_order")).toInt() != i
                   || old.value(QStringLiteral("is_archive")).toBool()) {
            if (!m_connection.execute(QStringLiteral("UPDATE idea_tags SET sort_order=?,is_archive=0,"
                "archived_at_ms=NULL,updated_at_ms=? WHERE idea_id=? AND tag=?"),
                {i, now, idea_id, tag})) { m_connection.rollback(); return false; }
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QString IdeaRepository::createIdeaWithTags(const QVariantMap &fields, const QStringList &new_tags)
{
    if (!m_connection.begin()) return {};
    const QString id = createIdea(fields);
    if (id.isEmpty()) { m_connection.rollback(); return {}; }
    // setTags owns a transaction, so insert the initial tags in this transaction directly.
    QSet<QString> seen;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    int order = 0;
    for (const QString &value : new_tags) {
        const QString tag = value.trimmed();
        if (tag.isEmpty() || seen.contains(tag)) continue;
        seen.insert(tag);
        if (!m_connection.execute(QStringLiteral("INSERT INTO idea_tags "
            "(idea_id,sort_order,tag,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?)"),
            {id, order++, tag, now, now})) { m_connection.rollback(); return {}; }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return {}; }
    return id;
}

QString IdeaRepository::recordUsage(const QString &idea_id, const QString &project_id,
                                    const QString &target_kind, const QString &target_id)
{
    if (idea(idea_id).isEmpty() || project_id.isEmpty()
        || target_kind.isEmpty() || target_id.isEmpty()) return {};
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral("INSERT INTO idea_usages "
        "(id,idea_id,project_id,target_kind,target_id,used_at_ms,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?,?)"),
        {id, idea_id, project_id, target_kind, target_id, now, now, now})) return {};
    return id;
}

bool IdeaRepository::deleteUsage(const QString &usage_id)
{ return m_connection.remove(QStringLiteral("idea_usages"), usage_id); }
bool IdeaRepository::revokeUsage(const QString &usage_id)
{ return deleteUsage(usage_id); }

bool IdeaRepository::deleteIdea(const QString &idea_id)
{
    if (idea(idea_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM idea_usages WHERE idea_id=?"), {idea_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM idea_tags WHERE idea_id=?"), {idea_id})
        || !m_connection.remove(QStringLiteral("ideas"), idea_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
