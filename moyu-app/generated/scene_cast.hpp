#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 场景登场名单
struct SceneCast {
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString scene_id; // 场景 ID
    QString persona_id; // 登场人物卡或临时角色 ID
    qint64 sort_order{}; // 名单显示顺序
    qint64 created_at_ms{}; // 加入场景名单的时间
    qint64 updated_at_ms{}; // 名单记录最后修改时间

    static SceneCast fromVarMap(const QVariantMap& map)
    {
        SceneCast result;
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scene_cast.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "scene_cast.chapter_id");
        result.scene_id = mapping::mapRequired<QString>(map, QStringLiteral("scene_id"), "scene_cast.scene_id");
        result.persona_id = mapping::mapRequired<QString>(map, QStringLiteral("persona_id"), "scene_cast.persona_id");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "scene_cast.sort_order");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scene_cast.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scene_cast.updated_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("scene_id"), mapping::mapOutput(scene_id));
        map.insert(QStringLiteral("persona_id"), mapping::mapOutput(persona_id));
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        return map;
    }
};

namespace mapping {
inline SceneCast sceneCastFromRecord(const QSqlRecord& record)
{
    SceneCast result;
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scene_cast.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "scene_cast.chapter_id");
    result.scene_id = required<QString>(record, QStringLiteral("scene_id"), "scene_cast.scene_id");
    result.persona_id = required<QString>(record, QStringLiteral("persona_id"), "scene_cast.persona_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "scene_cast.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scene_cast.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scene_cast.updated_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
