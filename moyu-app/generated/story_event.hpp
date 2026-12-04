#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 已确认剧情事件
struct StoryEvent {
    QString id; // 已确认事件唯一 ID
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    std::optional<QString> scene_id; // 锚定场景
    std::optional<QString> beat_id; // 锚定节拍
    qint64 event_order{}; // 同一锚点下的事件顺序
    QString title; // 事件名称
    QString note; // 事件缘由／说明
    qint64 created_at_ms{}; // 确认时间
    qint64 updated_at_ms{}; // 事件记录最后修改时间，含归档或恢复
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static StoryEvent fromVarMap(const QVariantMap& map)
    {
        StoryEvent result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "story_events.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "story_events.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "story_events.chapter_id");
        result.scene_id = mapping::mapNullable<QString>(map, QStringLiteral("scene_id"), "story_events.scene_id");
        result.beat_id = mapping::mapNullable<QString>(map, QStringLiteral("beat_id"), "story_events.beat_id");
        result.event_order = mapping::mapRequired<qint64>(map, QStringLiteral("event_order"), "story_events.event_order");
        result.title = mapping::mapRequired<QString>(map, QStringLiteral("title"), "story_events.title");
        result.note = mapping::mapRequired<QString>(map, QStringLiteral("note"), "story_events.note");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "story_events.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "story_events.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "story_events.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "story_events.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("scene_id"), scene_id ? mapping::mapOutput(*scene_id) : QVariant{});
        map.insert(QStringLiteral("beat_id"), beat_id ? mapping::mapOutput(*beat_id) : QVariant{});
        map.insert(QStringLiteral("event_order"), mapping::mapOutput(event_order));
        map.insert(QStringLiteral("title"), mapping::mapOutput(title));
        map.insert(QStringLiteral("note"), mapping::mapOutput(note));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline StoryEvent storyEventFromRecord(const QSqlRecord& record)
{
    StoryEvent result;
    result.id = required<QString>(record, QStringLiteral("id"), "story_events.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "story_events.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "story_events.chapter_id");
    result.scene_id = nullable<QString>(record, QStringLiteral("scene_id"), "story_events.scene_id");
    result.beat_id = nullable<QString>(record, QStringLiteral("beat_id"), "story_events.beat_id");
    result.event_order = required<qint64>(record, QStringLiteral("event_order"), "story_events.event_order");
    result.title = required<QString>(record, QStringLiteral("title"), "story_events.title");
    result.note = required<QString>(record, QStringLiteral("note"), "story_events.note");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "story_events.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "story_events.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "story_events.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "story_events.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
