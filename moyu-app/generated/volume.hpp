#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 卷
struct Volume {
    QString id; // 卷唯一 ID
    QString project_id; // 所属项目 ID
    QString title; // 卷名
    QString outline_text; // 卷大纲
    qint64 sort_order{}; // 卷在项目内的顺序
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static Volume fromVarMap(const QVariantMap& map)
    {
        Volume result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "volumes.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "volumes.project_id");
        result.title = mapping::mapRequired<QString>(map, QStringLiteral("title"), "volumes.title");
        result.outline_text = mapping::mapRequired<QString>(map, QStringLiteral("outline_text"), "volumes.outline_text");
        result.sort_order = mapping::mapRequired<qint64>(map, QStringLiteral("sort_order"), "volumes.sort_order");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "volumes.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "volumes.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "volumes.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "volumes.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("title"), mapping::mapOutput(title));
        map.insert(QStringLiteral("outline_text"), mapping::mapOutput(outline_text));
        map.insert(QStringLiteral("sort_order"), mapping::mapOutput(sort_order));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline Volume volumeFromRecord(const QSqlRecord& record)
{
    Volume result;
    result.id = required<QString>(record, QStringLiteral("id"), "volumes.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "volumes.project_id");
    result.title = required<QString>(record, QStringLiteral("title"), "volumes.title");
    result.outline_text = required<QString>(record, QStringLiteral("outline_text"), "volumes.outline_text");
    result.sort_order = required<qint64>(record, QStringLiteral("sort_order"), "volumes.sort_order");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "volumes.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "volumes.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "volumes.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "volumes.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
