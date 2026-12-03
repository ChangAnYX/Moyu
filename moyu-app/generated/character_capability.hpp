#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 人物能力目录
struct CharacterCapability {
    QString id; // 能力唯一 ID
    QString project_id; // 所属项目 ID
    QString persona_id; // 所属完整人物卡 ID
    QString name; // 能力名称
    QString note; // 能力用途、限制或备注
    bool initial_unlocked{}; // 故事起点是否已解锁
    qint64 sort_order{}; // 能力目录显示顺序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline CharacterCapability characterCapabilityFromRecord(const QSqlRecord& record)
{
    CharacterCapability result;
    result.id = required<QString>(record, QStringLiteral("id"), "character_capabilities.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "character_capabilities.project_id");
    result.persona_id = required<QString>(record, QStringLiteral("persona_id"), "character_capabilities.persona_id");
    result.name = required<QString>(record, QStringLiteral("name"), "character_capabilities.name");
    result.note = required<QString>(record, QStringLiteral("note"), "character_capabilities.note");
    result.initial_unlocked = required<bool>(record, QStringLiteral("initial_unlocked"), "character_capabilities.initial_unlocked");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "character_capabilities.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "character_capabilities.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "character_capabilities.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "character_capabilities.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "character_capabilities.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
