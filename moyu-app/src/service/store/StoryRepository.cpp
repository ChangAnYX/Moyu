#include "StoryRepository.h"
#include "conn/SqliteConnection.h"

#include <QSet>

namespace {
const QStringList personaFields{QStringLiteral("profile_kind"), QStringLiteral("name"),
    QStringLiteral("role"), QStringLiteral("summary_text"), QStringLiteral("intro"),
    QStringLiteral("identity_text"), QStringLiteral("tags_text"), QStringLiteral("appearance"),
    QStringLiteral("physique"), QStringLiteral("personality"), QStringLiteral("background"),
    QStringLiteral("ability"), QStringLiteral("habits"), QStringLiteral("speech"),
    QStringLiteral("color"), QStringLiteral("initial_display_name"),
    QStringLiteral("initial_stage"), QStringLiteral("initial_state"),
    QStringLiteral("initial_reader_knowledge"), QStringLiteral("initial_disguise"),
    QStringLiteral("initial_knowledge_json")};
const QStringList capabilityFields{QStringLiteral("name"), QStringLiteral("note"),
    QStringLiteral("initial_unlocked"), QStringLiteral("sort_order")};
const QStringList loreFields{QStringLiteral("name"), QStringLiteral("category"),
    QStringLiteral("initial_state"), QStringLiteral("description"), QStringLiteral("rule_text"),
    QStringLiteral("limits_text"), QStringLiteral("examples"), QStringLiteral("author_notes"),
    QStringLiteral("connections_text"), QStringLiteral("icon")};
const QStringList itemFields{QStringLiteral("name"), QStringLiteral("note"),
    QStringLiteral("initial_owner_id"), QStringLiteral("initial_held")};
const QStringList relationFields{QStringLiteral("from_kind"), QStringLiteral("from_id"),
    QStringLiteral("to_kind"), QStringLiteral("to_id"), QStringLiteral("label"),
    QStringLiteral("direction"), QStringLiteral("note"), QStringLiteral("initial_active")};
}

StoryRepository::StoryRepository(SqliteConnection &connection) : m_connection(connection) {}

QVector<QVariantMap> StoryRepository::personas(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM personas WHERE project_id=? %1 "
                                             "ORDER BY created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap StoryRepository::persona(const QString &persona_id)
{ return m_connection.one(QStringLiteral("personas"), persona_id); }
QString StoryRepository::createPersona(const QString &project_id, const QVariantMap &fields)
{
    QVariantMap row = fields;
    row.insert(QStringLiteral("project_id"), project_id);
    QStringList allowed = personaFields;
    allowed << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("personas"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("profile_kind"),
                                QStringLiteral("name")});
}
bool StoryRepository::updatePersona(const QString &persona_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("personas"), persona_id, changes, personaFields); }
bool StoryRepository::setPersonaArchived(const QString &persona_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("personas"), persona_id, archived); }

QVector<QVariantMap> StoryRepository::capabilities(const QString &persona_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM character_capabilities WHERE persona_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {persona_id});
}
QVariantMap StoryRepository::capability(const QString &capability_id)
{ return m_connection.one(QStringLiteral("character_capabilities"), capability_id); }
QString StoryRepository::createCapability(const QString &persona_id, const QVariantMap &fields)
{
    const auto parent = persona(persona_id);
    if (parent.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("persona_id"), persona_id);
    row.insert(QStringLiteral("project_id"), parent.value(QStringLiteral("project_id")));
    QStringList allowed = capabilityFields;
    allowed << QStringLiteral("persona_id") << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("character_capabilities"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("persona_id"),
                                QStringLiteral("name")});
}
bool StoryRepository::updateCapability(const QString &capability_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("character_capabilities"), capability_id, changes, capabilityFields); }
bool StoryRepository::setCapabilityArchived(const QString &capability_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("character_capabilities"), capability_id, archived); }
bool StoryRepository::deleteCapability(const QString &capability_id)
{
    if (capability(capability_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {capability_id})
        || !m_connection.remove(QStringLiteral("character_capabilities"), capability_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QVector<QVariantMap> StoryRepository::loreEntries(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM lore_entries WHERE project_id=? %1 "
                                             "ORDER BY created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap StoryRepository::loreEntry(const QString &lore_id)
{ return m_connection.one(QStringLiteral("lore_entries"), lore_id); }
QString StoryRepository::createLoreEntry(const QString &project_id, const QVariantMap &fields)
{
    QVariantMap row = fields;
    row.insert(QStringLiteral("project_id"), project_id);
    QStringList allowed = loreFields;
    allowed << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("lore_entries"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("name")});
}
bool StoryRepository::updateLoreEntry(const QString &lore_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("lore_entries"), lore_id, changes, loreFields); }
bool StoryRepository::setLoreEntryArchived(const QString &lore_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("lore_entries"), lore_id, archived); }

QVector<QVariantMap> StoryRepository::importantItems(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM important_items WHERE project_id=? %1 "
                                             "ORDER BY created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap StoryRepository::importantItem(const QString &item_id)
{ return m_connection.one(QStringLiteral("important_items"), item_id); }
QString StoryRepository::createImportantItem(const QString &project_id, const QVariantMap &fields)
{
    const QString owner = fields.value(QStringLiteral("initial_owner_id")).toString();
    if (!owner.isEmpty() && persona(owner).value(QStringLiteral("project_id")).toString() != project_id)
        return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("project_id"), project_id);
    QStringList allowed = itemFields;
    allowed << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("important_items"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("name")});
}
bool StoryRepository::updateImportantItem(const QString &item_id, const QVariantMap &changes)
{
    if (changes.contains(QStringLiteral("initial_owner_id"))) {
        const QString owner = changes.value(QStringLiteral("initial_owner_id")).toString();
        if (!owner.isEmpty() && persona(owner).value(QStringLiteral("project_id"))
                                    != importantItem(item_id).value(QStringLiteral("project_id"))) return false;
    }
    return m_connection.update(QStringLiteral("important_items"), item_id, changes, itemFields);
}
bool StoryRepository::setImportantItemArchived(const QString &item_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("important_items"), item_id, archived); }
bool StoryRepository::deleteImportantItem(const QString &item_id)
{
    if (importantItem(item_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {item_id})
        || !m_connection.remove(QStringLiteral("important_items"), item_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QVector<QVariantMap> StoryRepository::relations(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM story_relations WHERE project_id=? %1 "
                                             "ORDER BY created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap StoryRepository::relation(const QString &relation_id)
{ return m_connection.one(QStringLiteral("story_relations"), relation_id); }

QVector<QVariantMap> StoryRepository::relationTargets(const QString &project_id, const QString &kind)
{
    if (kind == QLatin1String("character") || kind == QLatin1String("npc"))
        return m_connection.query(QStringLiteral("SELECT * FROM personas WHERE project_id=? "
                                                "AND profile_kind=? AND is_archive=0 ORDER BY name"),
                                  {project_id, kind});
    if (kind == QLatin1String("lore")) return loreEntries(project_id);
    return {};
}

QString StoryRepository::createRelation(const QString &project_id, const QVariantMap &fields)
{
    const QString fromKind = fields.value(QStringLiteral("from_kind")).toString();
    const QString toKind = fields.value(QStringLiteral("to_kind")).toString();
    const QString fromId = fields.value(QStringLiteral("from_id")).toString();
    const QString toId = fields.value(QStringLiteral("to_id")).toString();
    const QVariantMap from = fromKind == QLatin1String("lore") ? loreEntry(fromId) : persona(fromId);
    const QVariantMap to = toKind == QLatin1String("lore") ? loreEntry(toId) : persona(toId);
    if (!QSet<QString>{QStringLiteral("character"), QStringLiteral("npc"), QStringLiteral("lore")}.contains(fromKind)
        || !QSet<QString>{QStringLiteral("character"), QStringLiteral("npc"), QStringLiteral("lore")}.contains(toKind)
        || from.value(QStringLiteral("project_id")).toString() != project_id
        || to.value(QStringLiteral("project_id")).toString() != project_id
        || fromId == toId) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("project_id"), project_id);
    QStringList allowed = relationFields;
    allowed << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("story_relations"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("from_kind"),
                                QStringLiteral("from_id"), QStringLiteral("to_kind"),
                                QStringLiteral("to_id")});
}
bool StoryRepository::updateRelation(const QString &relation_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("story_relations"), relation_id, changes, relationFields); }
bool StoryRepository::setRelationArchived(const QString &relation_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("story_relations"), relation_id, archived); }
bool StoryRepository::deleteRelation(const QString &relation_id)
{
    if (relation(relation_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM scene_interaction_relations WHERE relation_id=?"), {relation_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {relation_id})
        || !m_connection.remove(QStringLiteral("story_relations"), relation_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool StoryRepository::deleteRelationsForTarget(const QString &target_id)
{
    const auto rows = m_connection.query(QStringLiteral("SELECT id FROM story_relations WHERE from_id=? OR to_id=?"),
                                         {target_id, target_id});
    for (const auto &row : rows) {
        const QString id = row.value(QStringLiteral("id")).toString();
        if (!m_connection.execute(QStringLiteral("DELETE FROM scene_interaction_relations WHERE relation_id=?"), {id})
            || !m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {id})
            || !m_connection.execute(QStringLiteral("DELETE FROM story_relations WHERE id=?"), {id})) return false;
    }
    return true;
}

bool StoryRepository::deletePersona(const QString &persona_id)
{
    if (persona(persona_id).isEmpty() || !m_connection.begin()) return false;
    const QStringList sql{
        QStringLiteral("UPDATE scene_beats SET pov_persona_id=NULL WHERE pov_persona_id=?"),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE persona_id=?"),
        QStringLiteral("DELETE FROM scene_cast WHERE persona_id=?"),
        QStringLiteral("DELETE FROM chapter_cast WHERE persona_id=?"),
        QStringLiteral("UPDATE important_items SET initial_owner_id=NULL WHERE initial_owner_id=?"),
        QStringLiteral("DELETE FROM event_effects WHERE target_id=?"),
        QStringLiteral("DELETE FROM character_capabilities WHERE persona_id=?")};
    for (const QString &statement : sql)
        if (!m_connection.execute(statement, {persona_id})) { m_connection.rollback(); return false; }
    if (!deleteRelationsForTarget(persona_id)
        || !m_connection.remove(QStringLiteral("personas"), persona_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool StoryRepository::deleteLoreEntry(const QString &lore_id)
{
    if (loreEntry(lore_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE target_id=?"), {lore_id})
        || !deleteRelationsForTarget(lore_id)
        || !m_connection.remove(QStringLiteral("lore_entries"), lore_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QString StoryRepository::createPersonaWithCapabilities(const QString &project_id,
    const QVariantMap &persona_fields, const QVector<QVariantMap> &capability_fields)
{
    if (!m_connection.begin()) return {};
    const QString id = createPersona(project_id, persona_fields);
    if (id.isEmpty()) { m_connection.rollback(); return {}; }
    for (const auto &fields : capability_fields)
        if (createCapability(id, fields).isEmpty()) { m_connection.rollback(); return {}; }
    if (!m_connection.commit()) { m_connection.rollback(); return {}; }
    return id;
}
