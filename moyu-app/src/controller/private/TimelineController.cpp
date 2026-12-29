#include "TimelineController.h"

#include "controller/base/EntityRegistration.h"
#include "service/store/TimelineRepository.h"

using moyu_generated::ChangeProposal;
using moyu_generated::EventEffect;
using moyu_generated::StoryEvent;

void TimelineController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("change_proposals", "project_id")
        .fields({"id", "project_id", "scene_id", "beat_id",
                 "is_archive", "archived_at_ms", "created_at_ms", "updated_at_ms"},
                false, false, true)
        .fields({"chapter_id", "title", "note", "effects_json"}, false, false, true)
        .label("title", tr("候选标题"))
        .sortFields({"id", "title", "created_at_ms"})
        .registerAs(repo, "change_proposals");

    EntityConfigBuilder("story_events", "project_id")
        .fields({"id", "project_id", "chapter_id", "scene_id", "beat_id",
                 "event_order", "is_archive", "archived_at_ms", "created_at_ms",
                 "updated_at_ms"}, false, false, true)
        .fields({"title", "note"}, false, false, true)
        .label("title", tr("事件标题"))
        .sortFields({"id", "event_order", "created_at_ms"})
        .registerAs(repo, "story_events");
}

TimelineController::TimelineController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

TimelineController::~TimelineController() = default;

TimelineRepository &TimelineController::repository()
{
    if (!m_repository) m_repository = std::make_unique<TimelineRepository>(repositoryRuntime());
    return *m_repository;
}

QVariantMap TimelineController::createProposal(const QVariantMap &fields)
{
    return createOne(repository(), &TimelineRepository::createProposal, fields,
                     {"id", "project_id", "chapter_id", "title", "note", "effects_json"});
}

QVariantMap TimelineController::updateProposal(const QString &proposalId,
                                               const QVariantMap &fields)
{
    try {
        if (!repository().proposal(proposalId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Proposal not found"));
        const auto updated = repository().updateProposal(proposalId, fields);
        if (!updated)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid proposal"));
        emit changed();
        return reply(ResponseCode::Ok, updated->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::deleteProposal(const QString &proposalId)
{
    return execute(repository(), &TimelineRepository::deleteProposal,
                   &TimelineRepository::proposal, proposalId, proposalId);
}

QVector<EventEffect> TimelineController::effectInput(const QVariantList &values)
{
    QVector<EventEffect> result;
    result.reserve(values.size());
    for (const QVariant &value : values)
        result.append(createInput<EventEffect>(value.toMap(),
                      {"project_id", "event_id", "effect_type", "target_id", "payload_json"}));
    return result;
}


QVariantMap TimelineController::setEventArchived(const QString &eventId, bool archived)
{ return execute(repository(), &TimelineRepository::setEventArchived,
                 &TimelineRepository::event, eventId, eventId, archived); }
QVariantMap TimelineController::deleteEvent(const QString &eventId)
{ return execute(repository(), &TimelineRepository::deleteEvent,
                 &TimelineRepository::event, eventId, eventId); }
QVariantMap TimelineController::effects(const QString &eventId, bool includeArchived)
{ return readList(repository(), &TimelineRepository::effects, eventId, includeArchived); }

QVariantMap TimelineController::createEventWithEffects(const QVariantMap &fields,
                                                       const QVariantList &effects)
{
    try {
        const auto created = repository().createEventWithEffects(
            createInput<StoryEvent>(fields, {"id", "project_id", "chapter_id", "title", "note"}),
            effectInput(effects));
        if (!created)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid event or effects"));
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::replaceEventEffects(const QString &eventId,
                                                     const QVariantList &effects)
{
    try {
        if (!repository().event(eventId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Event not found"));
        if (!repository().replaceEventEffects(eventId, effectInput(effects)))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid effects"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().effects(eventId)));
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::confirmProposal(const QString &proposalId)
{
    try {
        if (!repository().proposal(proposalId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Proposal not found"));
        const auto created = repository().confirmProposal(proposalId);
        if (!created)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid proposal"));
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::confirmProposal(const QString &proposalId,
                                                const QVariantMap &eventFields,
                                                const QVariantList &effects)
{
    try {
        if (!repository().proposal(proposalId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Proposal not found"));
        const auto created = repository().confirmProposal(
            proposalId, createInput<StoryEvent>(eventFields,
                         {"id", "project_id", "chapter_id", "title", "note"}),
            effectInput(effects));
        if (!created)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid event or effects"));
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::eventsWithEffects(const QString &projectId)
{
    try {
        QVariantList result;
        for (const EventWithEffects &item : repository().eventsWithEffects(projectId)) {
            QVariantMap event = item.event.toVarMap();
            event.insert(QStringLiteral("effects"), rows(item.effects));
            result.append(event);
        }
        return reply(ResponseCode::Ok, result);
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap TimelineController::reorderEvents(const QString &chapterId,
                                              const QStringList &eventIds)
{
    try {
        if (!repository().reorderEvents(chapterId, eventIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid event order"));
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) { return failure(error); }
}
