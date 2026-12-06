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

    static SceneInteractionRelation fromVarMap(const QVariantMap& map)
    {
        SceneInteractionRelation result;
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scene_interaction_relations.project_id");
        result.interaction_id = mapping::mapRequired<QString>(map, QStringLiteral("interaction_id"), "scene_interaction_relations.interaction_id");
        result.relation_id = mapping::mapRequired<QString>(map, QStringLiteral("relation_id"), "scene_interaction_relations.relation_id");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scene_interaction_relations.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scene_interaction_relations.updated_at_ms");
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
    return result;
}
} // namespace mapping
} // namespace moyu_generated
