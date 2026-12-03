#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 场景互动
struct SceneInteraction {
    QString id; // 互动唯一 ID
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString scene_id; // 所属场景 ID
    QString summary; // 互动如何推进情节或呈现关系
    qint64 sort_order{}; // 互动在场景内的顺序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline SceneInteraction sceneInteractionFromRecord(const QSqlRecord& record)
{
    SceneInteraction result;
    result.id = required<QString>(record, QStringLiteral("id"), "scene_interactions.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scene_interactions.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "scene_interactions.chapter_id");
    result.scene_id = required<QString>(record, QStringLiteral("scene_id"), "scene_interactions.scene_id");
    result.summary = required<QString>(record, QStringLiteral("summary"), "scene_interactions.summary");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "scene_interactions.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scene_interactions.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scene_interactions.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "scene_interactions.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "scene_interactions.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
