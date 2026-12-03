#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 灵感标签
struct IdeaTag {
    QString idea_id; // 所属灵感 ID
    qint64 sort_order{}; // 标签显示顺序
    QString tag; // 单个标签内容
    qint64 created_at_ms{}; // 标签加入时间
    qint64 updated_at_ms{}; // 标签记录最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline IdeaTag ideaTagFromRecord(const QSqlRecord& record)
{
    IdeaTag result;
    result.idea_id = required<QString>(record, QStringLiteral("idea_id"), "idea_tags.idea_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "idea_tags.sort_order");
    result.tag = required<QString>(record, QStringLiteral("tag"), "idea_tags.tag");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "idea_tags.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "idea_tags.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "idea_tags.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "idea_tags.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
