#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 场景
struct Scene {
    QString id; // 场景唯一 ID
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    QString title; // 场景标题；迁移旧数据时不自动解析标题里的地点或时间
    QString summary; // 本场内容
    QString goal; // 本场人物目标
    QString conflict; // 阻碍或冲突
    QString outcome; // 场景结果及对后续的推动
    QString author_notes; // 不进入正文的作者备注
    QString emotion; // 情绪方向
    QString dialogue; // 对话方向
    QString focus; // 写作重点
    qint64 sort_order{}; // 场景在章节内的顺序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static Scene fromVarMap(const QVariantMap& map)
    {
        Scene result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "scenes.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "scenes.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "scenes.chapter_id");
        result.title = mapping::mapRequired<QString>(map, QStringLiteral("title"), "scenes.title");
        result.summary = mapping::mapRequired<QString>(map, QStringLiteral("summary"), "scenes.summary");
        result.goal = mapping::mapRequired<QString>(map, QStringLiteral("goal"), "scenes.goal");
        result.conflict = mapping::mapRequired<QString>(map, QStringLiteral("conflict"), "scenes.conflict");
        result.outcome = mapping::mapRequired<QString>(map, QStringLiteral("outcome"), "scenes.outcome");
        result.author_notes = mapping::mapRequired<QString>(map, QStringLiteral("author_notes"), "scenes.author_notes");
        result.emotion = mapping::mapRequired<QString>(map, QStringLiteral("emotion"), "scenes.emotion");
        result.dialogue = mapping::mapRequired<QString>(map, QStringLiteral("dialogue"), "scenes.dialogue");
        result.focus = mapping::mapRequired<QString>(map, QStringLiteral("focus"), "scenes.focus");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "scenes.sort_order");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "scenes.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "scenes.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "scenes.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "scenes.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("title"), mapping::mapOutput(title));
        map.insert(QStringLiteral("summary"), mapping::mapOutput(summary));
        map.insert(QStringLiteral("goal"), mapping::mapOutput(goal));
        map.insert(QStringLiteral("conflict"), mapping::mapOutput(conflict));
        map.insert(QStringLiteral("outcome"), mapping::mapOutput(outcome));
        map.insert(QStringLiteral("author_notes"), mapping::mapOutput(author_notes));
        map.insert(QStringLiteral("emotion"), mapping::mapOutput(emotion));
        map.insert(QStringLiteral("dialogue"), mapping::mapOutput(dialogue));
        map.insert(QStringLiteral("focus"), mapping::mapOutput(focus));
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline Scene sceneFromRecord(const QSqlRecord& record)
{
    Scene result;
    result.id = required<QString>(record, QStringLiteral("id"), "scenes.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "scenes.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "scenes.chapter_id");
    result.title = required<QString>(record, QStringLiteral("title"), "scenes.title");
    result.summary = required<QString>(record, QStringLiteral("summary"), "scenes.summary");
    result.goal = required<QString>(record, QStringLiteral("goal"), "scenes.goal");
    result.conflict = required<QString>(record, QStringLiteral("conflict"), "scenes.conflict");
    result.outcome = required<QString>(record, QStringLiteral("outcome"), "scenes.outcome");
    result.author_notes = required<QString>(record, QStringLiteral("author_notes"), "scenes.author_notes");
    result.emotion = required<QString>(record, QStringLiteral("emotion"), "scenes.emotion");
    result.dialogue = required<QString>(record, QStringLiteral("dialogue"), "scenes.dialogue");
    result.focus = required<QString>(record, QStringLiteral("focus"), "scenes.focus");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "scenes.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "scenes.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "scenes.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "scenes.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "scenes.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
