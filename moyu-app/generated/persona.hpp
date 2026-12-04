#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include "record_mapping.hpp"

namespace moyu_generated {

// 完整人物卡与临时角色
struct Persona {
    QString id; // 人物唯一 ID；临时角色升级为人物卡时保留 ID
    QString project_id; // 所属项目 ID
    QString profile_kind; // 档案类型：完整人物卡或临时角色
    QString name; // 姓名
    QString role; // 角色类型／临时角色身份
    QString summary_text; // 人物简述；对应现有模型的简介内容
    QString intro; // 临时角色的简单介绍、动机与故事作用
    QString identity_text; // 实际身份
    QString tags_text; // 人物标签原始文本
    QString appearance; // 容貌／外貌特征
    QString physique; // 身材、体态
    QString personality; // 性格
    QString background; // 背景经历
    QString ability; // 能力／特长概述
    QString habits; // 习惯／行为
    QString speech; // 语言风格
    QString color; // 人物卡或关系图的颜色
    QString initial_display_name; // 故事起点的对外名字
    QString initial_stage; // 故事起点的剧情阶段
    QString initial_state; // 故事起点的此刻状态
    QString initial_reader_knowledge; // 故事起点读者对该人物的认知
    bool initial_disguise{}; // 故事起点是否处于伪装状态
    QString initial_knowledge_json; // 故事起点其他人物对其身份的认知
    qint64 created_at_ms{}; // 创建时间
    qint64 updated_at_ms{}; // 最后修改时间
    bool is_archive{}; // 是否归档；true 为已归档，false 为正常使用
    std::optional<qint64> archived_at_ms; // 最近一次归档时间；未归档时为空

    static Persona fromVarMap(const QVariantMap& map)
    {
        Persona result;
        result.id = mapping::mapRequired<QString>(map, QStringLiteral("id"), "personas.id");
        result.project_id = mapping::mapRequired<QString>(map, QStringLiteral("project_id"), "personas.project_id");
        result.profile_kind = mapping::mapRequired<QString>(map, QStringLiteral("profile_kind"), "personas.profile_kind");
        result.name = mapping::mapRequired<QString>(map, QStringLiteral("name"), "personas.name");
        result.role = mapping::mapRequired<QString>(map, QStringLiteral("role"), "personas.role");
        result.summary_text = mapping::mapRequired<QString>(map, QStringLiteral("summary_text"), "personas.summary_text");
        result.intro = mapping::mapRequired<QString>(map, QStringLiteral("intro"), "personas.intro");
        result.identity_text = mapping::mapRequired<QString>(map, QStringLiteral("identity_text"), "personas.identity_text");
        result.tags_text = mapping::mapRequired<QString>(map, QStringLiteral("tags_text"), "personas.tags_text");
        result.appearance = mapping::mapRequired<QString>(map, QStringLiteral("appearance"), "personas.appearance");
        result.physique = mapping::mapRequired<QString>(map, QStringLiteral("physique"), "personas.physique");
        result.personality = mapping::mapRequired<QString>(map, QStringLiteral("personality"), "personas.personality");
        result.background = mapping::mapRequired<QString>(map, QStringLiteral("background"), "personas.background");
        result.ability = mapping::mapRequired<QString>(map, QStringLiteral("ability"), "personas.ability");
        result.habits = mapping::mapRequired<QString>(map, QStringLiteral("habits"), "personas.habits");
        result.speech = mapping::mapRequired<QString>(map, QStringLiteral("speech"), "personas.speech");
        result.color = mapping::mapRequired<QString>(map, QStringLiteral("color"), "personas.color");
        result.initial_display_name = mapping::mapRequired<QString>(map, QStringLiteral("initial_display_name"), "personas.initial_display_name");
        result.initial_stage = mapping::mapRequired<QString>(map, QStringLiteral("initial_stage"), "personas.initial_stage");
        result.initial_state = mapping::mapRequired<QString>(map, QStringLiteral("initial_state"), "personas.initial_state");
        result.initial_reader_knowledge = mapping::mapRequired<QString>(map, QStringLiteral("initial_reader_knowledge"), "personas.initial_reader_knowledge");
        result.initial_disguise = mapping::mapRequired<bool>(map, QStringLiteral("initial_disguise"), "personas.initial_disguise");
        result.initial_knowledge_json = mapping::mapRequired<QString>(map, QStringLiteral("initial_knowledge_json"), "personas.initial_knowledge_json");
        result.created_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("created_at_ms"), "personas.created_at_ms");
        result.updated_at_ms = mapping::mapRequired<qint64>(map, QStringLiteral("updated_at_ms"), "personas.updated_at_ms");
        result.is_archive = mapping::mapRequired<bool>(map, QStringLiteral("is_archive"), "personas.is_archive");
        result.archived_at_ms = mapping::mapNullable<qint64>(map, QStringLiteral("archived_at_ms"), "personas.archived_at_ms");
        return result;
    }

    QVariantMap toVarMap() const
    {
        QVariantMap map;
        map.insert(QStringLiteral("id"), mapping::mapOutput(id));
        map.insert(QStringLiteral("project_id"), mapping::mapOutput(project_id));
        map.insert(QStringLiteral("profile_kind"), mapping::mapOutput(profile_kind));
        map.insert(QStringLiteral("name"), mapping::mapOutput(name));
        map.insert(QStringLiteral("role"), mapping::mapOutput(role));
        map.insert(QStringLiteral("summary_text"), mapping::mapOutput(summary_text));
        map.insert(QStringLiteral("intro"), mapping::mapOutput(intro));
        map.insert(QStringLiteral("identity_text"), mapping::mapOutput(identity_text));
        map.insert(QStringLiteral("tags_text"), mapping::mapOutput(tags_text));
        map.insert(QStringLiteral("appearance"), mapping::mapOutput(appearance));
        map.insert(QStringLiteral("physique"), mapping::mapOutput(physique));
        map.insert(QStringLiteral("personality"), mapping::mapOutput(personality));
        map.insert(QStringLiteral("background"), mapping::mapOutput(background));
        map.insert(QStringLiteral("ability"), mapping::mapOutput(ability));
        map.insert(QStringLiteral("habits"), mapping::mapOutput(habits));
        map.insert(QStringLiteral("speech"), mapping::mapOutput(speech));
        map.insert(QStringLiteral("color"), mapping::mapOutput(color));
        map.insert(QStringLiteral("initial_display_name"), mapping::mapOutput(initial_display_name));
        map.insert(QStringLiteral("initial_stage"), mapping::mapOutput(initial_stage));
        map.insert(QStringLiteral("initial_state"), mapping::mapOutput(initial_state));
        map.insert(QStringLiteral("initial_reader_knowledge"), mapping::mapOutput(initial_reader_knowledge));
        map.insert(QStringLiteral("initial_disguise"), mapping::mapOutput(initial_disguise));
        map.insert(QStringLiteral("initial_knowledge_json"), mapping::mapOutput(initial_knowledge_json));
        map.insert(QStringLiteral("created_at_ms"), mapping::mapOutput(created_at_ms));
        map.insert(QStringLiteral("updated_at_ms"), mapping::mapOutput(updated_at_ms));
        map.insert(QStringLiteral("is_archive"), mapping::mapOutput(is_archive));
        map.insert(QStringLiteral("archived_at_ms"), archived_at_ms ? mapping::mapOutput(*archived_at_ms) : QVariant{});
        return map;
    }
};

namespace mapping {
inline Persona personaFromRecord(const QSqlRecord& record)
{
    Persona result;
    result.id = required<QString>(record, QStringLiteral("id"), "personas.id");
    result.project_id = required<QString>(record, QStringLiteral("project_id"), "personas.project_id");
    result.profile_kind = required<QString>(record, QStringLiteral("profile_kind"), "personas.profile_kind");
    result.name = required<QString>(record, QStringLiteral("name"), "personas.name");
    result.role = required<QString>(record, QStringLiteral("role"), "personas.role");
    result.summary_text = required<QString>(record, QStringLiteral("summary_text"), "personas.summary_text");
    result.intro = required<QString>(record, QStringLiteral("intro"), "personas.intro");
    result.identity_text = required<QString>(record, QStringLiteral("identity_text"), "personas.identity_text");
    result.tags_text = required<QString>(record, QStringLiteral("tags_text"), "personas.tags_text");
    result.appearance = required<QString>(record, QStringLiteral("appearance"), "personas.appearance");
    result.physique = required<QString>(record, QStringLiteral("physique"), "personas.physique");
    result.personality = required<QString>(record, QStringLiteral("personality"), "personas.personality");
    result.background = required<QString>(record, QStringLiteral("background"), "personas.background");
    result.ability = required<QString>(record, QStringLiteral("ability"), "personas.ability");
    result.habits = required<QString>(record, QStringLiteral("habits"), "personas.habits");
    result.speech = required<QString>(record, QStringLiteral("speech"), "personas.speech");
    result.color = required<QString>(record, QStringLiteral("color"), "personas.color");
    result.initial_display_name = required<QString>(record, QStringLiteral("initial_display_name"), "personas.initial_display_name");
    result.initial_stage = required<QString>(record, QStringLiteral("initial_stage"), "personas.initial_stage");
    result.initial_state = required<QString>(record, QStringLiteral("initial_state"), "personas.initial_state");
    result.initial_reader_knowledge = required<QString>(record, QStringLiteral("initial_reader_knowledge"), "personas.initial_reader_knowledge");
    result.initial_disguise = required<bool>(record, QStringLiteral("initial_disguise"), "personas.initial_disguise");
    result.initial_knowledge_json = required<QString>(record, QStringLiteral("initial_knowledge_json"), "personas.initial_knowledge_json");
    result.created_at_ms = required<qint64>(record, QStringLiteral("created_at_ms"), "personas.created_at_ms");
    result.updated_at_ms = required<qint64>(record, QStringLiteral("updated_at_ms"), "personas.updated_at_ms");
    result.is_archive = required<bool>(record, QStringLiteral("is_archive"), "personas.is_archive");
    result.archived_at_ms = nullable<qint64>(record, QStringLiteral("archived_at_ms"), "personas.archived_at_ms");
    return result;
}
} // namespace mapping
} // namespace moyu_generated
