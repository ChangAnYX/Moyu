#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 互动关联关系
struct SceneInteractionRelation {
    QString project_id; // 所属项目 ID
    QString interaction_id; // 场景互动 ID
    QString relation_id; // 与该互动关联的关系 ID
    qint64 created_at_ms{}; // 关联建立时间
    qint64 updated_at_ms{}; // 关联最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static SceneInteractionRelation fromVarMap(const QVariantMap& map)
    {
        SceneInteractionRelation result;
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scene_interaction_relations.project_id");
        result.interaction_id = mapping::mapRequired<QString>(map, QStringLiteral("interaction_id"), "scene_interaction_relations.interaction_id");
        result.relation_id = mapping::mapRequired<QString>(map, QStringLiteral("relation_id"), "scene_interaction_relations.relation_id");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scene_interaction_relations.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scene_interaction_relations.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "scene_interaction_relations.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "scene_interaction_relations.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("interaction_id"), mapping::mapOutput(interaction_id));
        map.insert(QStringLiteral("relation_id"), mapping::mapOutput(relation_id));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline SceneInteractionRelation sceneInteractionRelationFromRecord(const QSqlRecord& record)
{
    SceneInteractionRelation result;
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scene_interaction_relations.project_id");
    result.interaction_id = required<QString>(record, QStringLiteral("interaction_id"), "scene_interaction_relations.interaction_id");
    result.relation_id = required<QString>(record, QStringLiteral("relation_id"), "scene_interaction_relations.relation_id");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scene_interaction_relations.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scene_interaction_relations.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "scene_interaction_relations.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "scene_interaction_relations.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
