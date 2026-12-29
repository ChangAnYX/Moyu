#pragma once

#include "service/store/base/IRepository.h"

#include "../../../generated/chapter.hpp"
#include "../../../generated/scene.hpp"
#include "../../../generated/scene_beat.hpp"
#include "../../../generated/scene_interaction.hpp"
#include "../../../generated/chapter_cast.hpp"
#include "../../../generated/scene_cast.hpp"
#include "../../../generated/scene_pov_persona.hpp"
#include "../../../generated/scene_interaction_relation.hpp"

#include <QPair>
#include <QStringList>
#include <QVector>
#include <optional>

class RepositoryRuntime;
class WritingController;

class WritingRepository final : public IRepository
{
public:
    explicit WritingRepository(RepositoryRuntime &runtime);
    std::optional<moyu_generated::Chapter> createChapter(const QString &volume_id,
                                                         const QString &title);
    std::optional<moyu_generated::Scene> createScene(const QString &chapter_id,
                                                     const QString &title);
    std::optional<moyu_generated::SceneBeat> createBeat(const QString &scene_id,
                                                        const QString &text);
    std::optional<moyu_generated::SceneInteraction> createInteraction(const QString &scene_id,
                                                                      const QString &summary);
    bool deleteChapter(const QString &chapter_id);

    bool deleteScene(const QString &scene_id);

    bool deleteBeat(const QString &beat_id);

    bool deleteInteraction(const QString &interaction_id);

    QVector<moyu_generated::ChapterCast> chapterCast(const QString &chapter_id);
    QVector<moyu_generated::SceneCast> sceneCast(const QString &scene_id);
    QVector<moyu_generated::ScenePovPersona> scenePovPersonas(const QString &scene_id);
    QVector<moyu_generated::SceneInteractionRelation> interactionRelations(const QString &interaction_id);
    QVector<moyu_generated::ChapterCast> projectChapterCast(const QString &project_id);
    QVector<moyu_generated::SceneCast> projectSceneCast(const QString &project_id);
    QVector<moyu_generated::SceneInteractionRelation> projectInteractionRelations(const QString &project_id);

    // 在单个事务内移动章节到目标卷并调整顺序，拒绝跨项目移动。
    bool moveChapter(const QString &chapter_id, const QString &volume_id, int sort_order);
    // 按完整 ID 列表重排卷内章节；列表不完整或含跨卷 ID 时不写入。
    bool reorderChapters(const QString &volume_id, const QStringList &chapter_ids);
    // 原子应用项目内章节的卷归属与全书顺序，用于拖拽和撤销。
    bool applyChapterOrder(const QString &project_id,
                           const QVector<QPair<QString, QString>> &chapter_volume_order);
    // 按完整 ID 列表重排章节内场景；列表不完整或含跨章 ID 时不写入。
    bool reorderScenes(const QString &chapter_id, const QStringList &scene_ids);
    // 按完整 ID 列表重排场景内节拍；列表不完整或含跨场景 ID 时不写入。
    bool reorderBeats(const QString &scene_id, const QStringList &beat_ids);
    // 原子替换章节登场名单，保持未变化关联的创建时间。
    bool setChapterCast(const QString &chapter_id, const QStringList &persona_ids);
    // 原子替换场景登场名单，成员必须属于同一项目。
    bool setSceneCast(const QString &scene_id, const QStringList &persona_ids);
    // 原子替换场景视角人物；已被节拍引用的关联不能被移除。
    bool setScenePovPersonas(const QString &scene_id, const QStringList &persona_ids);
    // 原子替换互动引用的关系类型，成员必须属于同一项目。
    bool setInteractionRelations(const QString &interaction_id, const QStringList &relation_ids);

private:
    friend class WritingController;
    QVector<moyu_generated::Chapter> chapters(const QString &project_id, bool include_archived = false);
    std::optional<moyu_generated::Chapter> chapter(const QString &chapter_id);
    std::optional<moyu_generated::Scene> scene(const QString &scene_id);
    std::optional<moyu_generated::SceneBeat> beat(const QString &beat_id);
    std::optional<moyu_generated::SceneInteraction> interaction(const QString &interaction_id);
};
