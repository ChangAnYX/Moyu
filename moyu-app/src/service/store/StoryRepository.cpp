#include "StoryRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QStringList>
#include <QUuid>

using moyu_generated::LoreEntry;
using moyu_generated::Persona;
using moyu_generated::StoryRelation;

StoryRepository::StoryRepository() : m_connection(SqliteConnection::instance()) {}

QVector<Persona> StoryRepository::personas(const QString &project_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM personas WHERE project_id=? %1 ORDER BY created_at_ms,id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {project_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::personaFromRecord);
}

std::optional<Persona> StoryRepository::persona(const QString &persona_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM personas WHERE id=? LIMIT 1"),
                                    {persona_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::personaFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}




QVector<LoreEntry> StoryRepository::loreEntries(const QString &project_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM lore_entries WHERE project_id=? %1 ORDER BY created_at_ms,id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {project_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::loreEntryFromRecord);
}

std::optional<LoreEntry> StoryRepository::loreEntry(const QString &lore_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM lore_entries WHERE id=? LIMIT 1"),
                                    {lore_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::loreEntryFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}





std::optional<StoryRelation> StoryRepository::relation(const QString &relation_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM story_relations WHERE id=? LIMIT 1"),
                                    {relation_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::storyRelationFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

bool StoryRepository::validRelationTarget(
    const QString &project_id, const QString &kind, const QString &id)
{
    if (kind == QLatin1String("lore")) {
        const auto row = loreEntry(id);
        return row && row->project_id == project_id;
    }
    if (kind == QLatin1String("character") || kind == QLatin1String("npc")) {
        const auto row = persona(id);
        return row && row->project_id == project_id && row->profile_kind == kind;
    }
    return false;
}

QVector<RelationTarget> StoryRepository::relationTargets(const QString &project_id, const QString &kind)
{
    QVector<RelationTarget> result;
    if (kind == QLatin1String("character") || kind == QLatin1String("npc")) {
        auto query = m_connection.query(QStringLiteral(
            "SELECT * FROM personas WHERE project_id=? AND profile_kind=? "
            "AND is_archive=0 ORDER BY name"), {project_id, kind});
        for (const Persona &row : moyu_generated::mapping::mapAll(
                 query, moyu_generated::mapping::personaFromRecord))
            result.append(RelationTarget{row});
    } else if (kind == QLatin1String("lore")) {
        for (const LoreEntry &row : loreEntries(project_id))
            result.append(RelationTarget{row});
    }
    return result;
}

std::optional<StoryRelation> StoryRepository::createRelation(StoryRelation value)
{
    if (value.project_id.isEmpty() || value.from_id == value.to_id
        || !validRelationTarget(value.project_id, value.from_kind, value.from_id)
        || !validRelationTarget(value.project_id, value.to_kind, value.to_id)) return std::nullopt;
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    value.is_archive = false;
    value.archived_at_ms.reset();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO story_relations (id,project_id,from_kind,from_id,to_kind,to_id,"
        "label,direction,note,initial_active,created_at_ms,updated_at_ms)"
        " VALUES (?,?,?,?,?,?,?,?,?,?,?,?)"),
        {value.id, value.project_id, value.from_kind, value.from_id,
         value.to_kind, value.to_id, value.label, value.direction, value.note,
         value.initial_active ? 1 : 0, value.created_at_ms, value.updated_at_ms}))
        return std::nullopt;
    return relation(value.id);
}

bool StoryRepository::updateRelation(const StoryRelation &value)
{
    const auto old = relation(value.id);
    if (!old || value.from_id == value.to_id
        || !validRelationTarget(old->project_id, value.from_kind, value.from_id)
        || !validRelationTarget(old->project_id, value.to_kind, value.to_id)) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE story_relations SET from_kind=?,from_id=?,to_kind=?,to_id=?,"
        "label=?,direction=?,note=?,initial_active=?,updated_at_ms=? WHERE id=?"),
        {value.from_kind, value.from_id, value.to_kind, value.to_id,
         value.label, value.direction, value.note, value.initial_active ? 1 : 0,
         QDateTime::currentMSecsSinceEpoch(), value.id});
}


bool StoryRepository::deleteRelation(const QString &relation_id)
{
    if (!relation(relation_id) || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral(
            "DELETE FROM scene_interaction_relations WHERE relation_id=?"), {relation_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"),
                                 {relation_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM story_relations WHERE id=?"),
                                 {relation_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool StoryRepository::deleteRelationsForTarget(const QString &target_id)
{
    auto rows = m_connection.query(QStringLiteral(
        "SELECT id FROM story_relations WHERE from_id=? OR to_id=?"), {target_id, target_id});
    if (!rows.isActive()) return false;
    QStringList ids;
    while (rows.next()) ids.append(rows.value(0).toString());
    if (rows.lastError().isValid()) return false;
    rows.finish();
    for (const QString &id : ids) {
        if (!m_connection.execute(QStringLiteral(
                "DELETE FROM scene_interaction_relations WHERE relation_id=?"), {id})
            || !m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {id})
            || !m_connection.execute(QStringLiteral("DELETE FROM story_relations WHERE id=?"), {id}))
            return false;
    }
    return true;
}

bool StoryRepository::deletePersona(const QString &persona_id)
{
    if (!persona(persona_id) || !m_connection.begin()) return false;
    const QStringList sql{
        QStringLiteral("UPDATE scene_beats SET pov_persona_id=NULL WHERE pov_persona_id=?"),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE persona_id=?"),
        QStringLiteral("DELETE FROM scene_cast WHERE persona_id=?"),
        QStringLiteral("DELETE FROM chapter_cast WHERE persona_id=?"),
        QStringLiteral("DELETE FROM event_effects WHERE target_id=?")};
    for (const QString &statement : sql)
        if (!m_connection.execute(statement, {persona_id})) { m_connection.rollback(); return false; }
    if (!deleteRelationsForTarget(persona_id)
        || !m_connection.execute(QStringLiteral("DELETE FROM personas WHERE id=?"), {persona_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool StoryRepository::deleteLoreEntry(const QString &lore_id)
{
    if (!loreEntry(lore_id) || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {lore_id})
        || !deleteRelationsForTarget(lore_id)
        || !m_connection.execute(QStringLiteral("DELETE FROM lore_entries WHERE id=?"), {lore_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
