#include "StoryController.h"

#include "controller/base/EntityRegistration.h"
#include "service/store/StoryRepository.h"

using moyu_generated::LoreEntry;
using moyu_generated::Persona;
using moyu_generated::StoryRelation;

void StoryController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("personas", "project_id")
        .allowCreate()
        .fields({"id", "project_id", "is_archive", "archived_at_ms",
                 "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"profile_kind", "name", "role", "summary_text", "intro",
                 "identity_text", "tags_text", "appearance", "physique", "personality",
                 "background", "ability", "habits", "speech", "color",
                 "initial_display_name", "initial_stage", "initial_state",
                 "initial_reader_knowledge", "initial_disguise", "initial_knowledge_json"},
                true, true, true)
        .label("name", tr("人物姓名"))
        .sortFields({"id", "name", "created_at_ms"})
        .registerAs(repo, "personas");

    EntityConfigBuilder("lore_entries", "project_id")
        .allowCreate()
        .fields({"id", "project_id", "is_archive", "archived_at_ms",
                 "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"name", "category", "initial_state", "description", "rule_text",
                 "limits_text", "examples", "author_notes", "connections_text", "icon"},
                true, true, true)
        .label("name", tr("设定名称"))
        .sortFields({"id", "name", "category", "created_at_ms"})
        .registerAs(repo, "lore_entries");

    EntityConfigBuilder("story_relations", "project_id")
        .fields({"id", "project_id", "from_kind", "from_id", "to_kind", "to_id",
                 "is_archive", "archived_at_ms", "created_at_ms", "updated_at_ms"},
                false, false, true)
        .fields({"label", "direction", "note", "initial_active"}, false, false, true)
        .label("label", tr("关系名称"))
        .sortFields({"id", "label"})
        .registerAs(repo, "story_relations");
}

StoryController::StoryController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

StoryController::~StoryController() = default;

StoryRepository &StoryController::repository()
{
    if (!m_repository) m_repository = std::make_unique<StoryRepository>(repositoryRuntime());
    return *m_repository;
}

QVariantMap StoryController::deletePersona(const QString &personaId)
{ return execute(repository(), &StoryRepository::deletePersona, &StoryRepository::persona,
                 personaId, personaId); }

QVariantMap StoryController::deleteLoreEntry(const QString &loreId)
{ return execute(repository(), &StoryRepository::deleteLoreEntry, &StoryRepository::loreEntry,
                 loreId, loreId); }

QVariantMap StoryController::createRelation(const QVariantMap &fields)
{
    return createOne(repository(), &StoryRepository::createRelation, fields,
                     {"id", "project_id", "from_kind", "from_id", "to_kind", "to_id",
                      "label", "direction", "note"});
}
QVariantMap StoryController::updateRelation(const QVariantMap &record)
{ return updateOne(repository(), &StoryRepository::relation, &StoryRepository::updateRelation, record); }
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
