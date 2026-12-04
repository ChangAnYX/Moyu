#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 设定
struct LoreEntry {
    QString id; // 设定唯一 ID
    QString project_id; // 所属项目 ID
    QString name; // 设定名称
    QString category; // 分类／类型，如地点、规则、组织、技术、能力、道具
    QString initial_state; // 故事起点的设定状态
    QString description; // 核心概述
    QString rule_text; // 规则与适用条件
    QString limits_text; // 限制／代价
    QString examples; // 故事表现／线索
    QString author_notes; // 作者备注
    QString connections_text; // 现有示例数据中的关联说明文本；正式关系另存
    QString icon; // 列表展示图标
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static LoreEntry fromVarMap(const QVariantMap& map)
    {
        LoreEntry result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "lore_entries.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "lore_entries.project_id");
        result.name = mapping::mapRequired<QString>(map, QStringLiteral("name"), "lore_entries.name");
        result.category = mapping::mapRequired<QString>(map, QStringLiteral("category"), "lore_entries.category");
        result.initial_state = mapping::mapRequired<QString>(map, QStringLiteral("initial_state"), "lore_entries.initial_state");
        result.description = mapping::mapRequired<QString>(map, QStringLiteral("description"), "lore_entries.description");
        result.rule_text = mapping::mapRequired<QString>(map, QStringLiteral("rule_text"), "lore_entries.rule_text");
        result.limits_text = mapping::mapRequired<QString>(map, QStringLiteral("limits_text"), "lore_entries.limits_text");
        result.examples = mapping::mapRequired<QString>(map, QStringLiteral("examples"), "lore_entries.examples");
        result.author_notes = mapping::mapRequired<QString>(map, QStringLiteral("author_notes"), "lore_entries.author_notes");
        result.connections_text = mapping::mapRequired<QString>(map, QStringLiteral("connections_text"), "lore_entries.connections_text");
        result.icon = mapping::mapRequired<QString>(map, QStringLiteral("icon"), "lore_entries.icon");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "lore_entries.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "lore_entries.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "lore_entries.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "lore_entries.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("name"), mapping::mapOutput(name));
        map.insert(QStringLiteral("category"), mapping::mapOutput(category));
        map.insert(QStringLiteral("initial_state"), mapping::mapOutput(initial_state));
        map.insert(QStringLiteral("description"), mapping::mapOutput(description));
        map.insert(QStringLiteral("rule_text"), mapping::mapOutput(rule_text));
        map.insert(QStringLiteral("limits_text"), mapping::mapOutput(limits_text));
        map.insert(QStringLiteral("examples"), mapping::mapOutput(examples));
        map.insert(QStringLiteral("author_notes"), mapping::mapOutput(author_notes));
        map.insert(QStringLiteral("connections_text"), mapping::mapOutput(connections_text));
        map.insert(QStringLiteral("icon"), mapping::mapOutput(icon));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline LoreEntry loreEntryFromRecord(const QSqlRecord& record)
{
    LoreEntry result;
    result.id = required<QString>(record, QStringLiteral("id"), "lore_entries.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "lore_entries.project_id");
    result.name = required<QString>(record, QStringLiteral("name"), "lore_entries.name");
    result.category = required<QString>(record, QStringLiteral("category"), "lore_entries.category");
    result.initial_state = required<QString>(record, QStringLiteral("initial_state"), "lore_entries.initial_state");
    result.description = required<QString>(record, QStringLiteral("description"), "lore_entries.description");
    result.rule_text = required<QString>(record, QStringLiteral("rule_text"), "lore_entries.rule_text");
    result.limits_text = required<QString>(record, QStringLiteral("limits_text"), "lore_entries.limits_text");
    result.examples = required<QString>(record, QStringLiteral("examples"), "lore_entries.examples");
    result.author_notes = required<QString>(record, QStringLiteral("author_notes"), "lore_entries.author_notes");
    result.connections_text = required<QString>(record, QStringLiteral("connections_text"), "lore_entries.connections_text");
    result.icon = required<QString>(record, QStringLiteral("icon"), "lore_entries.icon");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "lore_entries.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "lore_entries.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "lore_entries.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "lore_entries.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
