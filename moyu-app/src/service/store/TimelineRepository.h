#pragma once

#include <QVariantMap>
#include <QVector>

class SqliteConnection;
class Store;

class TimelineRepository final
{
public:
    QVector<QVariantMap> proposals(const QString &chapter_id, bool include_archived = false);
    QVariantMap proposal(const QString &proposal_id);
    QString createProposal(const QString &chapter_id, const QVariantMap &fields);
    bool updateProposal(const QString &proposal_id, const QVariantMap &changes);
    bool setProposalArchived(const QString &proposal_id, bool archived);
    bool deleteProposal(const QString &proposal_id);

    QVector<QVariantMap> events(const QString &chapter_id, bool include_archived = false);
    QVariantMap event(const QString &event_id);
    QString createEvent(const QString &chapter_id, const QVariantMap &fields);
    bool updateEvent(const QString &event_id, const QVariantMap &changes);
    bool setEventArchived(const QString &event_id, bool archived);
    bool deleteEvent(const QString &event_id);
    QVector<QVariantMap> effects(const QString &event_id, bool include_archived = false);

    // 在事务内创建事件及有序影响，失败时不留下空事件。
    QString createEventWithEffects(const QString &chapter_id, const QVariantMap &event_fields,
                                   const QVector<QVariantMap> &effect_fields);
    // 用新的完整影响列表替换事件影响；排序和元数据由仓储维护。
    bool replaceEventEffects(const QString &event_id,
                             const QVector<QVariantMap> &effect_fields);
    // 把候选转成确认事件，并在同一事务中删除候选；schema 不存确认状态。
    QString confirmProposal(const QString &proposal_id);
    // 用校验后的事件数据确认候选，创建事件及影响并删除候选，整体事务提交。
    QString confirmProposal(const QString &proposal_id, const QVariantMap &event_fields,
                            const QVector<QVariantMap> &effect_fields);
    // 按章节顺序返回事件以及每个事件的影响，供时间线计算使用。
    QVector<QVariantMap> eventsWithEffects(const QString &project_id);
    // 只在同一章节内调整事件次序，保证一组事件同时更新或回滚。
    bool reorderEvents(const QString &chapter_id, const QStringList &event_ids);

private:
    friend class Store;
    explicit TimelineRepository(SqliteConnection &connection);
    bool validLocation(const QString &chapter_id, const QVariantMap &fields);
    bool insertEffects(const QString &event_id, const QVector<QVariantMap> &effect_fields);
    SqliteConnection &m_connection;
};
