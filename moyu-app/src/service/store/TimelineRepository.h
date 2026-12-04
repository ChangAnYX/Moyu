#pragma once

#include "../../../generated/change_proposal.hpp"
#include "../../../generated/story_event.hpp"
#include "../../../generated/event_effect.hpp"

#include <QVector>
#include <QStringList>
#include <optional>

class SqliteConnection;

struct EventWithEffects {
    moyu_generated::StoryEvent event;
    QVector<moyu_generated::EventEffect> effects;
};

class TimelineRepository final
{
public:
    TimelineRepository();
    QVector<moyu_generated::ChangeProposal> proposals(const QString &chapter_id, bool include_archived = false);
    std::optional<moyu_generated::ChangeProposal> proposal(const QString &proposal_id);
    std::optional<moyu_generated::ChangeProposal> createProposal(moyu_generated::ChangeProposal value);
    bool updateProposal(const moyu_generated::ChangeProposal &value);
    bool setProposalArchived(const QString &proposal_id, bool archived);
    bool deleteProposal(const QString &proposal_id);

    QVector<moyu_generated::StoryEvent> events(const QString &chapter_id, bool include_archived = false);
    std::optional<moyu_generated::StoryEvent> event(const QString &event_id);
    std::optional<moyu_generated::StoryEvent> createEvent(moyu_generated::StoryEvent value);
    bool updateEvent(const moyu_generated::StoryEvent &value);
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
    bool validLocation(const QString &chapter_id, const std::optional<QString> &scene_id,
                       const std::optional<QString> &beat_id);
    bool insertEffects(const moyu_generated::StoryEvent &event,
                       const QVector<moyu_generated::EventEffect> &effect_fields);
    SqliteConnection &m_connection;
};
