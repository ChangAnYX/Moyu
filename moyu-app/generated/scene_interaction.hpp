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

    static SceneInteraction fromVarMap(const QVariantMap& map)
    {
        SceneInteraction result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "scene_interactions.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scene_interactions.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "scene_interactions.chapter_id");
        result.scene_id = mapping::mapRequired<QString>(map, QStringLiteral("scene_id"), "scene_interactions.scene_id");
        result.summary = mapping::mapRequired<QString>(map, QStringLiteral("summary"), "scene_interactions.summary");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "scene_interactions.sort_order");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scene_interactions.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scene_interactions.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "scene_interactions.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "scene_interactions.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("scene_id"), mapping::mapOutput(scene_id));
        map.insert(QStringLiteral("summary"), mapping::mapOutput(summary));
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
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
