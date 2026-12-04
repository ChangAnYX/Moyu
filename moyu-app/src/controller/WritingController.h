#pragma once

#include "IController.h"

#include <memory>

class WritingRepository;

class WritingController final : public IController
{
    Q_OBJECT
public:
    explicit WritingController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~WritingController() override;

    Q_INVOKABLE QVariantMap chapters(const QString &projectId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap chapter(const QString &chapterId);
    Q_INVOKABLE QVariantMap createChapter(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateChapter(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setChapterArchived(const QString &chapterId, bool archived);
    Q_INVOKABLE QVariantMap deleteChapter(const QString &chapterId);

    Q_INVOKABLE QVariantMap scenes(const QString &chapterId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap scene(const QString &sceneId);
    Q_INVOKABLE QVariantMap createScene(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateScene(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setSceneArchived(const QString &sceneId, bool archived);
    Q_INVOKABLE QVariantMap deleteScene(const QString &sceneId);

    Q_INVOKABLE QVariantMap beats(const QString &sceneId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap beat(const QString &beatId);
    Q_INVOKABLE QVariantMap createBeat(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateBeat(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setBeatArchived(const QString &beatId, bool archived);
    Q_INVOKABLE QVariantMap deleteBeat(const QString &beatId);

    Q_INVOKABLE QVariantMap interactions(const QString &sceneId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap interaction(const QString &interactionId);
    Q_INVOKABLE QVariantMap createInteraction(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateInteraction(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setInteractionArchived(const QString &interactionId, bool archived);
    Q_INVOKABLE QVariantMap deleteInteraction(const QString &interactionId);

    Q_INVOKABLE QVariantMap chapterCast(const QString &chapterId);
    Q_INVOKABLE QVariantMap sceneCast(const QString &sceneId);
    Q_INVOKABLE QVariantMap scenePovPersonas(const QString &sceneId);
    Q_INVOKABLE QVariantMap interactionRelations(const QString &interactionId);
    Q_INVOKABLE QVariantMap setChapterCast(const QString &chapterId, const QStringList &personaIds);
    Q_INVOKABLE QVariantMap setSceneCast(const QString &sceneId, const QStringList &personaIds);
    Q_INVOKABLE QVariantMap setScenePovPersonas(const QString &sceneId, const QStringList &personaIds);
    Q_INVOKABLE QVariantMap setInteractionRelations(const QString &interactionId, const QStringList &relationIds);

    Q_INVOKABLE QVariantMap moveChapter(const QString &chapterId, const QString &volumeId, int sortOrder);
    Q_INVOKABLE QVariantMap reorderChapters(const QString &volumeId, const QStringList &chapterIds);
    Q_INVOKABLE QVariantMap applyChapterOrder(const QString &projectId, const QVariantList &order);
    Q_INVOKABLE QVariantMap reorderScenes(const QString &chapterId, const QStringList &sceneIds);
    Q_INVOKABLE QVariantMap reorderBeats(const QString &sceneId, const QStringList &beatIds);

private:
    WritingRepository &repository();
    std::unique_ptr<WritingRepository> m_repository;
};
