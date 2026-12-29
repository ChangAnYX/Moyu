#pragma once

#include "service/store/base/IRepository.h"

#include "../../../generated/change_proposal.hpp"
#include "../../../generated/story_event.hpp"
#include "../../../generated/event_effect.hpp"

#include <QVector>
#include <QStringList>
#include <optional>

class RepositoryRuntime;
class TimelineController;

struct EventWithEffects {
    moyu_generated::StoryEvent event;
    QVector<moyu_generated::EventEffect> effects;
};

class TimelineRepository final : public IRepository
{
public:
    explicit TimelineRepository(RepositoryRuntime &runtime);
    std::optional<moyu_generated::ChangeProposal> createProposal(
        moyu_generated::ChangeProposal value);
    std::optional<moyu_generated::ChangeProposal> updateProposal(
        const QString &proposal_id, const QVariantMap &fields);
    bool deleteProposal(const QString &proposal_id);
    bool setEventArchived(const QString &event_id, bool archived);
    bool deleteEvent(const QString &event_id);
    QVector<moyu_generated::EventEffect> effects(const QString &event_id, bool include_archived = false);

    // 在事务内创建事件及有序影响，失败时不留下空事件。
    std::optional<moyu_generated::StoryEvent> createEventWithEffects(
        moyu_generated::StoryEvent value, const QVector<moyu_generated::EventEffect> &effect_fields);
    // 用新的完整影响列表替换事件影响；排序和元数据由仓储维护。
    bool replaceEventEffects(const QString &event_id,
                             const QVector<moyu_generated::EventEffect> &effect_fields);
    // 把候选转成确认事件，并在同一事务中删除候选；schema 不存确认状态。
    std::optional<moyu_generated::StoryEvent> confirmProposal(const QString &proposal_id);
    // 用校验后的事件数据确认候选，创建事件及影响并删除候选，整体事务提交。
    std::optional<moyu_generated::StoryEvent> confirmProposal(
        const QString &proposal_id, moyu_generated::StoryEvent value,
        const QVector<moyu_generated::EventEffect> &effect_fields);
    // 按章节顺序返回事件以及每个事件的影响，供时间线计算使用。
    QVector<EventWithEffects> eventsWithEffects(const QString &project_id);
    // 只在同一章节内调整事件次序，保证一组事件同时更新或回滚。
    bool reorderEvents(const QString &chapter_id, const QStringList &event_ids);

private:
    friend class TimelineController;
    std::optional<moyu_generated::ChangeProposal> proposal(const QString &proposal_id);
    std::optional<moyu_generated::StoryEvent> event(const QString &event_id);
    std::optional<moyu_generated::StoryEvent> createEvent(moyu_generated::StoryEvent value);
    bool validLocation(const QString &chapter_id, const std::optional<QString> &scene_id,
                       const std::optional<QString> &beat_id);
    bool insertEffects(const moyu_generated::StoryEvent &event,
                       const QVector<moyu_generated::EventEffect> &effect_fields);
    bool validEffect(const QString &project_id, const QString &type,
                     const QString &target_id, const QString &payload_json);
    bool validProposalEffects(const QString &project_id, const QString &effects_json);
};
