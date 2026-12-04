#include "StoryController.h"

#include "service/store/StoryRepository.h"

using moyu_generated::LoreEntry;
using moyu_generated::Persona;
using moyu_generated::StoryRelation;

StoryController::StoryController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

StoryController::~StoryController() = default;

StoryRepository &StoryController::repository()
{
    if (!m_repository) m_repository = std::make_unique<StoryRepository>();
    return *m_repository;
}

QVariantMap StoryController::personas(const QString &projectId, bool includeArchived)
{ return readList(repository(), &StoryRepository::personas, projectId, includeArchived); }
QVariantMap StoryController::persona(const QString &personaId)
{ return readOne(repository(), &StoryRepository::persona, personaId); }
QVariantMap StoryController::createPersona(const QVariantMap &fields)
{
    return createOne(repository(), &StoryRepository::createPersona, fields,
                     {"id", "project_id", "profile_kind", "name", "role", "summary_text",
                      "intro", "identity_text", "tags_text", "appearance", "physique",
                      "personality", "background", "ability", "habits", "speech", "color",
                      "initial_display_name", "initial_stage", "initial_state",
                      "initial_reader_knowledge", "initial_knowledge_json"});
}
QVariantMap StoryController::updatePersona(const QVariantMap &record)
{ return updateOne(repository(), &StoryRepository::persona, &StoryRepository::updatePersona, record); }
QVariantMap StoryController::setPersonaArchived(const QString &personaId, bool archived)
{ return execute(repository(), &StoryRepository::setPersonaArchived, &StoryRepository::persona,
                 personaId, personaId, archived); }
QVariantMap StoryController::deletePersona(const QString &personaId)
{ return execute(repository(), &StoryRepository::deletePersona, &StoryRepository::persona,
                 personaId, personaId); }

QVariantMap StoryController::loreEntries(const QString &projectId, bool includeArchived)
{ return readList(repository(), &StoryRepository::loreEntries, projectId, includeArchived); }
QVariantMap StoryController::loreEntry(const QString &loreId)
{ return readOne(repository(), &StoryRepository::loreEntry, loreId); }
QVariantMap StoryController::createLoreEntry(const QVariantMap &fields)
{
    return createOne(repository(), &StoryRepository::createLoreEntry, fields,
                     {"id", "project_id", "name", "category", "initial_state", "description",
                      "rule_text", "limits_text", "examples", "author_notes",
                      "connections_text", "icon"});
}
QVariantMap StoryController::updateLoreEntry(const QVariantMap &record)
{ return updateOne(repository(), &StoryRepository::loreEntry, &StoryRepository::updateLoreEntry, record); }
QVariantMap StoryController::setLoreEntryArchived(const QString &loreId, bool archived)
{ return execute(repository(), &StoryRepository::setLoreEntryArchived, &StoryRepository::loreEntry,
                 loreId, loreId, archived); }
QVariantMap StoryController::deleteLoreEntry(const QString &loreId)
{ return execute(repository(), &StoryRepository::deleteLoreEntry, &StoryRepository::loreEntry,
                 loreId, loreId); }

QVariantMap StoryController::relations(const QString &projectId, bool includeArchived)
{ return readList(repository(), &StoryRepository::relations, projectId, includeArchived); }
QVariantMap StoryController::relation(const QString &relationId)
{ return readOne(repository(), &StoryRepository::relation, relationId); }
QVariantMap StoryController::createRelation(const QVariantMap &fields)
{
    return createOne(repository(), &StoryRepository::createRelation, fields,
                     {"id", "project_id", "from_kind", "from_id", "to_kind", "to_id",
                      "label", "direction", "note"});
}
QVariantMap StoryController::updateRelation(const QVariantMap &record)
{ return updateOne(repository(), &StoryRepository::relation, &StoryRepository::updateRelation, record); }
QVariantMap StoryController::setRelationArchived(const QString &relationId, bool archived)
{ return execute(repository(), &StoryRepository::setRelationArchived, &StoryRepository::relation,
                 relationId, relationId, archived); }
QVariantMap StoryController::deleteRelation(const QString &relationId)
{ return execute(repository(), &StoryRepository::deleteRelation, &StoryRepository::relation,
                 relationId, relationId); }

QVariantMap StoryController::relationTargets(const QString &projectId, const QString &kind)
{
    try {
        QVariantList result;
        for (const RelationTarget &target : repository().relationTargets(projectId, kind)) {
            if (const auto *person = std::get_if<Persona>(&target))
                result.append(person->toVarMap());
            else if (const auto *lore = std::get_if<LoreEntry>(&target))
                result.append(lore->toVarMap());
        }
        return reply(ResponseCode::Ok, result);
    } catch (const std::exception &error) { return failure(error); }
}
