#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 作品项目
struct Project {
    QString id; // 项目唯一 ID
    QString title; // 书名
    QString genre; // 类型
    QString theme; // 题材／核心议题
    QString pov; // 叙事视角
    QString writing_style; // 默认文风；对应界面的“默认文风”
    QString synopsis; // 作品简介
    QString ai_rules; // AI 创作规则
    QString master_outline; // 全文大纲／故事主线
    std::optional<qint64> target_word_count; // 作品目标字数；实际字数由正文计算
    QString writing_status; // 写作中、暂停、完结等创作进度；与归档状态分开
    qint64 sort_order{}; // 项目列表排序值
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空
    std::optional<qint64> last_opened_at_ms; // 最近打开时间，用于“继续写作”排序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 项目基本资料最后修改时间
};

namespace mapping {
inline Project projectFromRecord(const QSqlRecord& record)
{
    Project result;
    result.id = required<QString>(record, QStringLiteral("id"), "projects.id");
    result.title = required<QString>(record, QStringLiteral("title"), "projects.title");
    result.genre = required<QString>(record, QStringLiteral("genre"), "projects.genre");
    result.theme = required<QString>(record, QStringLiteral("theme"), "projects.theme");
    result.pov = required<QString>(record, QStringLiteral("pov"), "projects.pov");
    result.writing_style = required<QString>(record, QStringLiteral("writing_style"), "projects.writing_style");
    result.synopsis = required<QString>(record, QStringLiteral("synopsis"), "projects.synopsis");
    result.ai_rules = required<QString>(record, QStringLiteral("ai_rules"), "projects.ai_rules");
    result.master_outline = required<QString>(record, QStringLiteral("master_outline"), "projects.master_outline");
    result.target_word_count = nullable<qint64>(record, QStringLiteral("target_word_count"), "projects.target_word_count");
    result.writing_status = required<QString>(record, QStringLiteral("writing_status"), "projects.writing_status");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "projects.sort_order");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "projects.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "projects.archived_at_ms");
    result.last_opened_at_ms = nullable<qint64>(record, QStringLiteral("last_opened_at_ms"), "projects.last_opened_at_ms");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "projects.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "projects.updated_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
