#include "IdeaController.h"

#include "controller/base/EntityRegistration.h"
#include "service/store/IdeaRepository.h"

using moyu_generated::Idea;
using moyu_generated::IdeaUsage;

void IdeaController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("ideas")
        .allowCreate()
        .fields({"id", "is_archive", "archived_at_ms", "created_at_ms",
                 "updated_at_ms"}, false, false, true)
        .fields({"project_id"}, true, false, true)
        .fields({"title", "category", "content", "type_code",
                 "status_code"}, true, true, true)
        .label("title", tr("灵感标题"))
        .label("category", tr("灵感分类"))
        .sortFields({"id", "title", "created_at_ms", "updated_at_ms"})
        .registerAs(repo, "ideas");

    EntityConfigBuilder("idea_usages", "idea_id")
        .fields({"id", "idea_id", "project_id", "target_kind", "target_id",
                 "used_at_ms", "created_at_ms", "updated_at_ms"}, false, false, true)
        .sortFields({"id", "used_at_ms"})
        .registerAs(repo, "idea_usages");
}

IdeaController::IdeaController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

IdeaController::~IdeaController() = default;

IdeaRepository &IdeaController::repository()
{
    if (!m_repository) m_repository = std::make_unique<IdeaRepository>(repositoryRuntime());
    return *m_repository;
}

QVariantMap IdeaController::deleteIdea(const QString &ideaId)
{
    return execute(repository(), &IdeaRepository::deleteIdea, &IdeaRepository::idea,
                   ideaId, ideaId);
}

QVariantMap IdeaController::usages(const QString &ideaId)
{ return readList(repository(), &IdeaRepository::usages, ideaId); }

QVariantMap IdeaController::recordUsage(const QVariantMap &fields)
{
    return createOne(repository(), &IdeaRepository::recordUsage, fields,
                     {"id", "idea_id", "project_id", "target_kind", "target_id"});
}

QVariantMap IdeaController::deleteUsage(const QString &usageId)
{
    try {
        if (!repository().deleteUsage(usageId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Usage not found"));
        emit changed();
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("id"), usageId}});
    } catch (const std::exception &error) { return failure(error); }
}
