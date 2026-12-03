#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 章节登场名单
struct ChapterCast {
    QString project_id; // 所属项目 ID
    QString chapter_id; // 章节 ID
    QString persona_id; // 登场人物卡或临时角色 ID
    qint64 sort_order{}; // 名单显示顺序
    qint64 created_at_ms{}; // 加入章节名单的时间
    qint64 updated_at_ms{}; // 名单记录最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline ChapterCast chapterCastFromRecord(const QSqlRecord& record)
{
    ChapterCast result;
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "chapter_cast.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "chapter_cast.chapter_id");
    result.persona_id = required<QString>(record, QStringLiteral("persona_id"), "chapter_cast.persona_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "chapter_cast.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "chapter_cast.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "chapter_cast.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "chapter_cast.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "chapter_cast.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
