#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 人物与设定的关系
struct StoryRelation {
    QString id; // 关系唯一 ID
    QString project_id; // 所属项目 ID
    QString from_kind; // 起点类型：人物或世界设定
    QString from_id; // 起点对象 ID
    QString to_kind; // 终点类型：人物或世界设定
    QString to_id; // 终点对象 ID
    QString label; // 关系类型名称
    QString direction; // 方向：双向或起点指向终点
    QString note; // 关系背景说明
    bool initial_active{}; // 故事起点关系是否成立
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static StoryRelation fromVarMap(const QVariantMap& map)
    {
        StoryRelation result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "story_relations.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "story_relations.project_id");
        result.from_kind = mapping::mapRequired<QString>(map, QStringLiteral("from_kind"), "story_relations.from_kind");
        result.from_id = mapping::mapRequired<QString>(map, QStringLiteral("from_id"), "story_relations.from_id");
        result.to_kind = mapping::mapRequired<QString>(map, QStringLiteral("to_kind"), "story_relations.to_kind");
        result.to_id = mapping::mapRequired<QString>(map, QStringLiteral("to_id"), "story_relations.to_id");
        result.label = mapping::mapRequired<QString>(map, QStringLiteral("label"), "story_relations.label");
        result.direction = mapping::mapRequired<QString>(map, QStringLiteral("direction"), "story_relations.direction");
        result.note = mapping::mapRequired<QString>(map, QStringLiteral("note"), "story_relations.note");
        result.initial_active = mapping::mapRequired<bool>(map, QStringLiteral("initial_active"), "story_relations.initial_active");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "story_relations.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "story_relations.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "story_relations.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "story_relations.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("from_kind"), mapping::mapOutput(from_kind));
        map.insert(QStringLiteral("from_id"), mapping::mapOutput(from_id));
        map.insert(QStringLiteral("to_kind"), mapping::mapOutput(to_kind));
        map.insert(QStringLiteral("to_id"), mapping::mapOutput(to_id));
        map.insert(QStringLiteral("label"), mapping::mapOutput(label));
        map.insert(QStringLiteral("direction"), mapping::mapOutput(direction));
        map.insert(QStringLiteral("note"), mapping::mapOutput(note));
        map.insert(QStringLiteral("initial_active"), mapping::mapOutput(initial_active));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline StoryRelation storyRelationFromRecord(const QSqlRecord& record)
{
    StoryRelation result;
    result.id = required<QString>(record, QStringLiteral("id"), "story_relations.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "story_relations.project_id");
    result.from_kind = required<QString>(record, QStringLiteral("from_kind"), "story_relations.from_kind");
    result.from_id = required<QString>(record, QStringLiteral("from_id"), "story_relations.from_id");
    result.to_kind = required<QString>(record, QStringLiteral("to_kind"), "story_relations.to_kind");
    result.to_id = required<QString>(record, QStringLiteral("to_id"), "story_relations.to_id");
    result.label = required<QString>(record, QStringLiteral("label"), "story_relations.label");
    result.direction = required<QString>(record, QStringLiteral("direction"), "story_relations.direction");
    result.note = required<QString>(record, QStringLiteral("note"), "story_relations.note");
    result.initial_active = required<bool>(record, QStringLiteral("initial_active"), "story_relations.initial_active");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "story_relations.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "story_relations.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "story_relations.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "story_relations.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
