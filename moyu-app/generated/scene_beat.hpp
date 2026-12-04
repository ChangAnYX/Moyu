#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 场景节拍
struct SceneBeat {
    QString id; // 节拍唯一 ID，可供剧情事件锚定
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString scene_id; // 所属场景 ID
    QString text; // 节拍内容
    std::optional<QString> pov_persona_id; // 本节拍采用的人物视角 ID；用于在场景内切换视角，为空时沿用上一节拍视角
    qint64 sort_order{}; // 节拍在场景内的顺序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static SceneBeat fromVarMap(const QVariantMap& map)
    {
        SceneBeat result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "scene_beats.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scene_beats.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "scene_beats.chapter_id");
        result.scene_id = mapping::mapRequired<QString>(map, QStringLiteral("scene_id"), "scene_beats.scene_id");
        result.text = mapping::mapRequired<QString>(map, QStringLiteral("text"), "scene_beats.text");
        result.pov_persona_id = mapping::mapNullable<QString>(map, QStringLiteral("pov_persona_id"), "scene_beats.pov_persona_id");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "scene_beats.sort_order");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scene_beats.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scene_beats.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "scene_beats.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "scene_beats.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("scene_id"), mapping::mapOutput(scene_id));
        map.insert(QStringLiteral("text"), mapping::mapOutput(text));
        map.insert(QStringLiteral("pov_persona_id"), pov_persona_id ? mapping::mapOutput(*pov_persona_id) : QVariant{});
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline SceneBeat sceneBeatFromRecord(const QSqlRecord& record)
{
    SceneBeat result;
    result.id = required<QString>(record, QStringLiteral("id"), "scene_beats.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scene_beats.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "scene_beats.chapter_id");
    result.scene_id = required<QString>(record, QStringLiteral("scene_id"), "scene_beats.scene_id");
    result.text = required<QString>(record, QStringLiteral("text"), "scene_beats.text");
    result.pov_persona_id = nullable<QString>(record, QStringLiteral("pov_persona_id"), "scene_beats.pov_persona_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "scene_beats.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scene_beats.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scene_beats.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "scene_beats.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "scene_beats.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
