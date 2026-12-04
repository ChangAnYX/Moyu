#pragma once

#include "../../../generated/persona.hpp"
#include "../../../generated/lore_entry.hpp"
#include "../../../generated/story_relation.hpp"

#include <QVector>
#include <optional>
#include <variant>

class SqliteConnection;

using RelationTarget = std::variant<moyu_generated::Persona, moyu_generated::LoreEntry>;

class StoryRepository final
{
public:
    StoryRepository();
    QVector<moyu_generated::Persona> personas(const QString &project_id, bool include_archived = false);
    std::optional<moyu_generated::Persona> persona(const QString &persona_id);
    std::optional<moyu_generated::Persona> createPersona(moyu_generated::Persona value);
    bool updatePersona(const moyu_generated::Persona &value);
    bool setPersonaArchived(const QString &persona_id, bool archived);
    bool deletePersona(const QString &persona_id);

    QVector<moyu_generated::LoreEntry> loreEntries(const QString &project_id, bool include_archived = false);
    std::optional<moyu_generated::LoreEntry> loreEntry(const QString &lore_id);
    std::optional<moyu_generated::LoreEntry> createLoreEntry(moyu_generated::LoreEntry value);
    bool updateLoreEntry(const moyu_generated::LoreEntry &value);
    bool setLoreEntryArchived(const QString &lore_id, bool archived);
    bool deleteLoreEntry(const QString &lore_id);

    QVector<moyu_generated::StoryRelation> relations(const QString &project_id, bool include_archived = false);
    std::optional<moyu_generated::StoryRelation> relation(const QString &relation_id);
    std::optional<moyu_generated::StoryRelation> createRelation(moyu_generated::StoryRelation value);
    bool updateRelation(const moyu_generated::StoryRelation &value);
    bool setRelationArchived(const QString &relation_id, bool archived);
    bool deleteRelation(const QString &relation_id);

    // 按项目与类型查询可作为关系端点的人物或设定。
    QVector<RelationTarget> relationTargets(const QString &project_id, const QString &kind);

private:
    bool deleteRelationsForTarget(const QString &target_id);
    bool validRelationTarget(const QString &project_id, const QString &kind, const QString &id);
    SqliteConnection &m_connection;
};
