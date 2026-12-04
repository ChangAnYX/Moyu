#pragma once

#include "IController.h"
#include "../../../generated/event_effect.hpp"

#include <memory>

class TimelineRepository;

class TimelineController final : public IController
{
    Q_OBJECT
public:
    explicit TimelineController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~TimelineController() override;

    Q_INVOKABLE QVariantMap proposals(const QString &chapterId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap proposal(const QString &proposalId);
    Q_INVOKABLE QVariantMap createProposal(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateProposal(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setProposalArchived(const QString &proposalId, bool archived);
    Q_INVOKABLE QVariantMap deleteProposal(const QString &proposalId);

    Q_INVOKABLE QVariantMap events(const QString &chapterId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap event(const QString &eventId);
    Q_INVOKABLE QVariantMap createEvent(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateEvent(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setEventArchived(const QString &eventId, bool archived);
    Q_INVOKABLE QVariantMap deleteEvent(const QString &eventId);
    Q_INVOKABLE QVariantMap effects(const QString &eventId, bool includeArchived = false);

    Q_INVOKABLE QVariantMap createEventWithEffects(const QVariantMap &fields, const QVariantList &effects);
    Q_INVOKABLE QVariantMap replaceEventEffects(const QString &eventId, const QVariantList &effects);
    Q_INVOKABLE QVariantMap confirmProposal(const QString &proposalId);
    Q_INVOKABLE QVariantMap confirmProposal(const QString &proposalId, const QVariantMap &eventFields,
                                           const QVariantList &effects);
    Q_INVOKABLE QVariantMap eventsWithEffects(const QString &projectId);
    Q_INVOKABLE QVariantMap reorderEvents(const QString &chapterId, const QStringList &eventIds);

private:
    TimelineRepository &repository();
    static QVector<moyu_generated::EventEffect> effectInput(const QVariantList &values);
    std::unique_ptr<TimelineRepository> m_repository;
};
