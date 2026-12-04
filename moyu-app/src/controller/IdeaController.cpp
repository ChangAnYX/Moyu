#include "IdeaController.h"

#include "service/store/IdeaRepository.h"

using moyu_generated::Idea;
using moyu_generated::IdeaUsage;

IdeaController::IdeaController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

IdeaController::~IdeaController() = default;

IdeaRepository &IdeaController::repository()
{
    if (!m_repository) m_repository = std::make_unique<IdeaRepository>();
    return *m_repository;
}

QVariantMap IdeaController::ideas(const QString &projectId, bool includeArchived)
{
    return readList(repository(), &IdeaRepository::ideas, projectId, includeArchived);
}

QVariantMap IdeaController::idea(const QString &ideaId)
{ return readOne(repository(), &IdeaRepository::idea, ideaId); }

QVariantMap IdeaController::createIdea(const QVariantMap &fields)
{
    return createOne(repository(), &IdeaRepository::createIdea, fields,
                     {"id", "title", "content", "type_code", "status_code"});
}

QVariantMap IdeaController::updateIdea(const QVariantMap &record)
{ return updateOne(repository(), &IdeaRepository::idea, &IdeaRepository::updateIdea, record); }

QVariantMap IdeaController::setIdeaArchived(const QString &ideaId, bool archived)
{
    return execute(repository(), &IdeaRepository::setIdeaArchived, &IdeaRepository::idea,
                   ideaId, ideaId, archived);
}

QVariantMap IdeaController::deleteIdea(const QString &ideaId)
{
    return execute(repository(), &IdeaRepository::deleteIdea, &IdeaRepository::idea,
                   ideaId, ideaId);
}

QVariantMap IdeaController::tags(const QString &ideaId, bool includeArchived)
{ return readList(repository(), &IdeaRepository::tags, ideaId, includeArchived); }

QVariantMap IdeaController::usages(const QString &ideaId, bool includeArchived)
{ return readList(repository(), &IdeaRepository::usages, ideaId, includeArchived); }

QVariantMap IdeaController::createIdeaWithTags(const QVariantMap &fields, const QStringList &tags)
{
    try {
        const auto created = repository().createIdeaWithTags(
            createInput<Idea>(fields, {"id", "title", "content", "type_code", "status_code"}), tags);
        if (!created) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid idea or tags"));
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap IdeaController::updateIdeaWithTags(const QVariantMap &record, const QStringList &tags)
{
    try {
        const Idea value = Idea::fromVarMap(record);
        if (value.id.isEmpty())
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Idea id is required"));
        if (!repository().idea(value.id))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Idea not found"));
        if (!repository().updateIdeaWithTags(value, tags))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid idea or tags"));
        const auto updated = repository().idea(value.id);
        emit changed();
        return updated ? reply(ResponseCode::Ok, updated->toVarMap())
                       : reply(ResponseCode::StorageError, {}, QStringLiteral("Updated idea not found"));
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap IdeaController::setTags(const QString &ideaId, const QStringList &tags)
{
    try {
        if (!repository().idea(ideaId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Idea not found"));
        if (!repository().setTags(ideaId, tags))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid tags"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().tags(ideaId)));
    } catch (const std::exception &error) { return failure(error); }
}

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

QVariantMap IdeaController::revokeUsage(const QString &usageId)
{ return deleteUsage(usageId); }
