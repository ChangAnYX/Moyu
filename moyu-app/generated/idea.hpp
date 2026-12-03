#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 灵感
struct Idea {
    QString id; // 灵感唯一 ID
    std::optional<QString> project_id; // 关联项目；为空时仍是当前的全局灵感
    QString title; // 一句话标题
    QString content; // 灵感内容
    QString type_code; // 类型：情节、人物、世界设定、场景、对白、主题、资料、其他
    QString status_code; // 整理状态：待整理、已采用、暂存
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
};

namespace mapping {
inline Idea ideaFromRecord(const QSqlRecord& record)
{
    Idea result;
    result.id = required<QString>(record, QStringLiteral("id"), "ideas.id");
    result.project_id = nullable<QString>(record, QStringLiteral("project_id"), "ideas.project_id");
    result.title = required<QString>(record, QStringLiteral("title"), "ideas.title");
    result.content = required<QString>(record, QStringLiteral("content"), "ideas.content");
    result.type_code = required<QString>(record, QStringLiteral("type_code"), "ideas.type_code");
    result.status_code = required<QString>(record, QStringLiteral("status_code"), "ideas.status_code");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "ideas.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "ideas.archived_at_ms");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "ideas.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "ideas.updated_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
