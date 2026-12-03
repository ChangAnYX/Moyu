#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 章节
struct Chapter {
    QString id; // 章节唯一 ID
    QString project_id; // 所属项目 ID
    QString volume_id; // 所属卷 ID
    QString title; // 章节标题
    QString summary; // 章节内容／目标
    QString body; // 章节正文
    std::optional<qint64> target_word_count; // 本章目标字数；实际字数由正文计算
    QString beats_text; // 章节侧栏“节拍（每行一项）”原始文本
    QString emotion; // 情绪方向
    QString dialogue; // 主要对话方向
    QString focus; // 写作重点
    QString status_code; // 审阅状态：草稿、待审阅、已定稿
    qint64 sort_order{}; // 章节在卷内的顺序；全书章节号按卷、章顺序计算
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 正文或大纲最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
};

namespace mapping {
inline Chapter chapterFromRecord(const QSqlRecord& record)
{
    Chapter result;
    result.id = required<QString>(record, QStringLiteral("id"), "chapters.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "chapters.project_id");
    result.volume_id = required<QString>(record, QStringLiteral("volume_id"), "chapters.volume_id");
    result.title = required<QString>(record, QStringLiteral("title"), "chapters.title");
    result.summary = required<QString>(record, QStringLiteral("summary"), "chapters.summary");
    result.body = required<QString>(record, QStringLiteral("body"), "chapters.body");
    result.target_word_count = nullable<qint64>(record, QStringLiteral("target_word_count"), "chapters.target_word_count");
    result.beats_text = required<QString>(record, QStringLiteral("beats_text"), "chapters.beats_text");
    result.emotion = required<QString>(record, QStringLiteral("emotion"), "chapters.emotion");
    result.dialogue = required<QString>(record, QStringLiteral("dialogue"), "chapters.dialogue");
    result.focus = required<QString>(record, QStringLiteral("focus"), "chapters.focus");
    result.status_code = required<QString>(record, QStringLiteral("status_code"), "chapters.status_code");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "chapters.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "chapters.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "chapters.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "chapters.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "chapters.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
