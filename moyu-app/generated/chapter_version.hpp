#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 章节正文版本
struct ChapterVersion {
    QString id; // 版本唯一 ID
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString label; // 版本名称
    QString kind; // 自动记录、人工记录或重要版本
    QString body; // 当时的正文快照
    qint64 word_count{}; // 该快照的字数
    qint64 created_at_ms{}; // 版本创建时间
    qint64 updated_at_ms{}; // 版本名称最后修改时间；正文快照不应改写
};

namespace mapping {
inline ChapterVersion chapterVersionFromRecord(const QSqlRecord& record)
{
    ChapterVersion result;
    result.id = required<QString>(record, QStringLiteral("id"), "chapter_versions.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "chapter_versions.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "chapter_versions.chapter_id");
    result.label = required<QString>(record, QStringLiteral("label"), "chapter_versions.label");
    result.kind = required<QString>(record, QStringLiteral("kind"), "chapter_versions.kind");
    result.body = required<QString>(record, QStringLiteral("body"), "chapter_versions.body");
    result.word_count = required<qint64>(record, QStringLiteral("word_count"), "chapter_versions.word_count");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "chapter_versions.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "chapter_versions.updated_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
