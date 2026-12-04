#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 事件影响项
struct EventEffect {
    QString project_id; // 所属项目 ID
    QString event_id; // 所属已确认事件 ID
    qint64 sort_order{}; // 影响项在事件中的顺序
    QString effect_type; // 影响类型：人物、设定、认知、关系、道具、能力或故去
    QString target_id; // 被影响的对象 ID，便于按对象查事件
    QString payload_json; // 变化字段、新值、操作及相关对象的完整内容
    qint64 created_at_ms{}; // 影响项创建时间
    qint64 updated_at_ms{}; // 影响项最后修改时间，含归档或恢复
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static EventEffect fromVarMap(const QVariantMap& map)
    {
        EventEffect result;
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "event_effects.project_id");
        result.event_id = mapping::mapRequired<QString>(map, QStringLiteral("event_id"), "event_effects.event_id");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "event_effects.sort_order");
        result.effect_type = mapping::mapRequired<QString>(map, QStringLiteral("effect_type"), "event_effects.effect_type");
        result.target_id = mapping::mapRequired<QString>(map, QStringLiteral("target_id"), "event_effects.target_id");
        result.payload_json = mapping::mapRequired<QString>(map, QStringLiteral("payload_json"), "event_effects.payload_json");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "event_effects.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "event_effects.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "event_effects.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "event_effects.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("event_id"), mapping::mapOutput(event_id));
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("effect_type"), mapping::mapOutput(effect_type));
        map.insert(QStringLiteral("target_id"), mapping::mapOutput(target_id));
        map.insert(QStringLiteral("payload_json"), mapping::mapOutput(payload_json));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline EventEffect eventEffectFromRecord(const QSqlRecord& record)
{
    EventEffect result;
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "event_effects.project_id");
    result.event_id = required<QString>(record, QStringLiteral("event_id"), "event_effects.event_id");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "event_effects.sort_order");
    result.effect_type = required<QString>(record, QStringLiteral("effect_type"), "event_effects.effect_type");
    result.target_id = required<QString>(record, QStringLiteral("target_id"), "event_effects.target_id");
    result.payload_json = required<QString>(record, QStringLiteral("payload_json"), "event_effects.payload_json");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "event_effects.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "event_effects.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "event_effects.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "event_effects.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
