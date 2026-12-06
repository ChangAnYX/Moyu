#include "IdeaRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>
#include <QUuid>

using moyu_generated::Idea;
using moyu_generated::IdeaUsage;

IdeaRepository::IdeaRepository() : m_connection(SqliteConnection::instance()) {}


std::optional<Idea> IdeaRepository::idea(const QString &idea_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM ideas WHERE id=? LIMIT 1"), {idea_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::ideaFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

QVector<IdeaUsage> IdeaRepository::usages(const QString &idea_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM idea_usages WHERE idea_id=? ORDER BY used_at_ms DESC, id"), {idea_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::ideaUsageFromRecord);
}

std::optional<IdeaUsage> IdeaRepository::recordUsage(IdeaUsage value)
{
    if (!idea(value.idea_id) || value.project_id.isEmpty()
        || value.target_kind.isEmpty() || value.target_id.isEmpty()) return std::nullopt;
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.used_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.created_at_ms = value.used_at_ms;
    value.updated_at_ms = value.used_at_ms;
    if (!m_connection.execute(QStringLiteral("INSERT INTO idea_usages "
        "(id,idea_id,project_id,target_kind,target_id,used_at_ms,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?,?)"),
        {value.id, value.idea_id, value.project_id, value.target_kind, value.target_id,
         value.used_at_ms, value.created_at_ms, value.updated_at_ms})) return std::nullopt;
    return value;
}

bool IdeaRepository::deleteUsage(const QString &usage_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT 1 FROM idea_usages WHERE id=? LIMIT 1"),
                                    {usage_id});
    if (!query.next()) return false;
    query.finish();
    return m_connection.execute(QStringLiteral("DELETE FROM idea_usages WHERE id=?"), {usage_id});
}

bool IdeaRepository::revokeUsage(const QString &usage_id)
{ return deleteUsage(usage_id); }

bool IdeaRepository::deleteIdea(const QString &idea_id)
{
    if (!idea(idea_id) || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM idea_usages WHERE idea_id=?"), {idea_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM ideas WHERE id=?"), {idea_id})) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
