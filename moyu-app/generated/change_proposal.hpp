#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 待确认变化候选
struct ChangeProposal {
    QString id; // 候选唯一 ID
    QString project_id; // 所属项目 ID
    QString chapter_id; // 所属章节 ID
    std::optional<QString> scene_id; // 锚定场景；为空表示章末
    std::optional<QString> beat_id; // 锚定节拍
    QString title; // 事件名称
    QString note; // 事件缘由／说明
    QString effects_json; // 待确认的各项变化；不参与当前状态计算
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static ChangeProposal fromVarMap(const QVariantMap& map)
    {
        ChangeProposal result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "change_proposals.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "change_proposals.project_id");
        result.chapter_id = mapping::mapRequired<QString>(map, QStringLiteral("chapter_id"), "change_proposals.chapter_id");
        result.scene_id = mapping::mapNullable<QString>(map, QStringLiteral("scene_id"), "change_proposals.scene_id");
        result.beat_id = mapping::mapNullable<QString>(map, QStringLiteral("beat_id"), "change_proposals.beat_id");
        result.title = mapping::mapRequired<QString>(map, QStringLiteral("title"), "change_proposals.title");
        result.note = mapping::mapRequired<QString>(map, QStringLiteral("note"), "change_proposals.note");
        result.effects_json = mapping::mapRequired<QString>(map, QStringLiteral("effects_json"), "change_proposals.effects_json");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "change_proposals.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "change_proposals.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "change_proposals.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "change_proposals.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("chapter_id"), mapping::mapOutput(chapter_id));
        map.insert(QStringLiteral("scene_id"), scene_id ? mapping::mapOutput(*scene_id) : QVariant{});
        map.insert(QStringLiteral("beat_id"), beat_id ? mapping::mapOutput(*beat_id) : QVariant{});
        map.insert(QStringLiteral("title"), mapping::mapOutput(title));
        map.insert(QStringLiteral("note"), mapping::mapOutput(note));
        map.insert(QStringLiteral("effects_json"), mapping::mapOutput(effects_json));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline ChangeProposal changeProposalFromRecord(const QSqlRecord& record)
{
    ChangeProposal result;
    result.id = required<QString>(record, QStringLiteral("id"), "change_proposals.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "change_proposals.project_id");
    result.chapter_id = required<QString>(record, QStringLiteral("chapter_id"), "change_proposals.chapter_id");
    result.scene_id = nullable<QString>(record, QStringLiteral("scene_id"), "change_proposals.scene_id");
    result.beat_id = nullable<QString>(record, QStringLiteral("beat_id"), "change_proposals.beat_id");
    result.title = required<QString>(record, QStringLiteral("title"), "change_proposals.title");
    result.note = required<QString>(record, QStringLiteral("note"), "change_proposals.note");
    result.effects_json = required<QString>(record, QStringLiteral("effects_json"), "change_proposals.effects_json");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "change_proposals.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "change_proposals.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "change_proposals.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "change_proposals.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
