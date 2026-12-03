#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 重要道具
struct ImportantItem {
    QString id; // 道具唯一 ID
    QString project_id; // 所属项目 ID
    QString name; // 道具名称
    QString note; // 用途／说明
    std::optional<QString> initial_owner_id; // 故事起点关联的人物 ID
    bool initial_held{}; // 故事起点该人物是否已持有
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline ImportantItem importantItemFromRecord(const QSqlRecord& record)
{
    ImportantItem result;
    result.id = required<QString>(record, QStringLiteral("id"), "important_items.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "important_items.project_id");
    result.name = required<QString>(record, QStringLiteral("name"), "important_items.name");
    result.note = required<QString>(record, QStringLiteral("note"), "important_items.note");
    result.initial_owner_id = nullable<QString>(record, QStringLiteral("initial_owner_id"), "important_items.initial_owner_id");
    result.initial_held = required<bool>(record, QStringLiteral("initial_held"), "important_items.initial_held");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "important_items.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "important_items.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "important_items.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "important_items.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
