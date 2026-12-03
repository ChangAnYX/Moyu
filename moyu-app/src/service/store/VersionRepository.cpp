#include "VersionRepository.h"
#include "conn/SqliteConnection.h"

namespace {
int countCharacters(const QString &body)
{
    int count = 0;
    for (const QChar character : body)
        if (!character.isSpace()) ++count;
    return count;
}
}

VersionRepository::VersionRepository(SqliteConnection &connection) : m_connection(connection) {}

QVector<QVariantMap> VersionRepository::versions(const QString &chapter_id)
{
    return m_connection.query(QStringLiteral("SELECT * FROM chapter_versions WHERE chapter_id=? "
                                             "ORDER BY created_at_ms DESC, id DESC"), {chapter_id});
}
QVariantMap VersionRepository::version(const QString &version_id)
{ return m_connection.one(QStringLiteral("chapter_versions"), version_id); }
QString VersionRepository::createVersion(const QString &chapter_id, const QVariantMap &fields)
{
    const auto parent = m_connection.one(QStringLiteral("chapters"), chapter_id);
    if (parent.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("chapter_id"), chapter_id);
    row.insert(QStringLiteral("project_id"), parent.value(QStringLiteral("project_id")));
    return m_connection.create(QStringLiteral("chapter_versions"), row,
                               {QStringLiteral("chapter_id"), QStringLiteral("project_id"),
                                QStringLiteral("label"), QStringLiteral("kind"),
                                QStringLiteral("body"), QStringLiteral("word_count")},
                               {QStringLiteral("chapter_id"), QStringLiteral("project_id"),
                                QStringLiteral("kind")});
}
bool VersionRepository::updateVersion(const QString &version_id, const QVariantMap &changes)
{
    return m_connection.update(QStringLiteral("chapter_versions"), version_id, changes,
                               {QStringLiteral("label")});
}
bool VersionRepository::deleteVersion(const QString &version_id)
{ return m_connection.remove(QStringLiteral("chapter_versions"), version_id); }

QString VersionRepository::createSnapshot(const QString &chapter_id, const QString &label,
                                          const QString &kind)
{
    const auto parent = m_connection.one(QStringLiteral("chapters"), chapter_id);
    if (parent.isEmpty() || kind.isEmpty()) return {};
    const QString body = parent.value(QStringLiteral("body")).toString();
    return createVersion(chapter_id,
                         {{QStringLiteral("label"), label}, {QStringLiteral("kind"), kind},
                          {QStringLiteral("body"), body},
                          {QStringLiteral("word_count"), countCharacters(body)}});
}

QVariantMap VersionRepository::compareVersions(const QString &left_id, const QString &right_id)
{
    const auto left = version(left_id);
    const auto right = version(right_id);
    if (left.isEmpty() || right.isEmpty()
        || left.value(QStringLiteral("chapter_id")) != right.value(QStringLiteral("chapter_id"))) return {};
    return {{QStringLiteral("left_id"), left_id}, {QStringLiteral("right_id"), right_id},
            {QStringLiteral("left_body"), left.value(QStringLiteral("body"))},
            {QStringLiteral("right_body"), right.value(QStringLiteral("body"))},
            {QStringLiteral("same"), left.value(QStringLiteral("body")) == right.value(QStringLiteral("body"))},
            {QStringLiteral("word_count_delta"), right.value(QStringLiteral("word_count")).toInt()
                                                     - left.value(QStringLiteral("word_count")).toInt()}};
}

bool VersionRepository::restoreVersion(const QString &version_id)
{
    const auto source = version(version_id);
    if (source.isEmpty() || !m_connection.begin()) return false;
    const QString chapterId = source.value(QStringLiteral("chapter_id")).toString();
    if (createSnapshot(chapterId, QStringLiteral("恢复前版本"), QStringLiteral("human")).isEmpty()
        || !m_connection.update(QStringLiteral("chapters"), chapterId,
                                {{QStringLiteral("body"), source.value(QStringLiteral("body"))}},
                                {QStringLiteral("body")})
        || createSnapshot(chapterId, QStringLiteral("恢复：")
            + source.value(QStringLiteral("label")).toString(), QStringLiteral("human")).isEmpty()) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
