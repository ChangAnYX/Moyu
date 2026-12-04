#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 灵感采用去向
struct IdeaUsage {
    QString id; // 采用记录唯一 ID；同一灵感可对应多处作品内容
    QString idea_id; // 来源灵感 ID
    QString project_id; // 采用该灵感的项目 ID
    QString target_kind; // 采用目标类型，如章节、场景、人物卡或世界设定
    QString target_id; // 采用目标 ID；与目标类型共同定位对象
    qint64 used_at_ms{}; // 实际采用时间
    qint64 created_at_ms{}; // 采用记录创建时间
    qint64 updated_at_ms{}; // 采用记录最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static IdeaUsage fromVarMap(const QVariantMap& map)
    {
        IdeaUsage result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "idea_usages.id");
        result.idea_id = mapping::mapRequired<QString>(map, QStringLiteral("idea_id"), "idea_usages.idea_id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "idea_usages.project_id");
        result.target_kind = mapping::mapRequired<QString>(map, QStringLiteral("target_kind"), "idea_usages.target_kind");
        result.target_id = mapping::mapRequired<QString>(map, QStringLiteral("target_id"), "idea_usages.target_id");
        result.used_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("used_at_ms"), "idea_usages.used_at_ms");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "idea_usages.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "idea_usages.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "idea_usages.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "idea_usages.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("idea_id"), mapping::mapOutput(idea_id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("target_kind"), mapping::mapOutput(target_kind));
        map.insert(QStringLiteral("target_id"), mapping::mapOutput(target_id));
        map.insert(QStringLiteral("used_at_ms"), mapping::mapOutput(used_at_ms));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline IdeaUsage ideaUsageFromRecord(const QSqlRecord& record)
{
    IdeaUsage result;
    result.id = required<QString>(record, QStringLiteral("id"), "idea_usages.id");
    result.idea_id = required<QString>(record, QStringLiteral("idea_id"), "idea_usages.idea_id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "idea_usages.project_id");
    result.target_kind = required<QString>(record, QStringLiteral("target_kind"), "idea_usages.target_kind");
    result.target_id = required<QString>(record, QStringLiteral("target_id"), "idea_usages.target_id");
    result.used_at_ms = required<qint64>(record, QStringLiteral("used_at_ms"), "idea_usages.used_at_ms");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "idea_usages.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "idea_usages.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "idea_usages.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "idea_usages.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
