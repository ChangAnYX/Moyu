#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 场景视角人物
struct ScenePovPersona {
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString scene_id; // 所属场景 ID
    QString persona_id; // 可用于本场视角写作的人物卡 ID；同一场景可关联多个人物
    qint64 sort_order{}; // 视角人物显示顺序；首位为本场默认视角
    qint64 created_at_ms{}; // 加入本场视角名单的时间
    qint64 updated_at_ms{}; // 视角名单记录最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline ScenePovPersona scenePovPersonaFromRecord(const QSqlRecord& record)
{
    ScenePovPersona result;
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scene_pov_personas.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "scene_pov_personas.chapter_id");
    result.scene_id = required<QString>(record, QStringLiteral("scene_id"), "scene_pov_personas.scene_id");
    result.persona_id = required<QString>(record, QStringLiteral("persona_id"), "scene_pov_personas.persona_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "scene_pov_personas.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scene_pov_personas.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scene_pov_personas.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "scene_pov_personas.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "scene_pov_personas.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
