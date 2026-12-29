#pragma once

#include "controller/base/IController.h"

#include <memory>

class WritingRepository;

class WritingController final : public IController
{
    Q_OBJECT
public:
    static void registerEntity(GenericRepository &repo);

    explicit WritingController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~WritingController() override;

    Q_INVOKABLE QVariantMap createChapter(const QString &volumeId, const QString &title);
    Q_INVOKABLE QVariantMap createScene(const QString &chapterId, const QString &title);
    Q_INVOKABLE QVariantMap createBeat(const QString &sceneId, const QString &text);
    Q_INVOKABLE QVariantMap createInteraction(const QString &sceneId, const QString &summary);

    Q_INVOKABLE QVariantMap deleteChapter(const QString &chapterId);

    Q_INVOKABLE QVariantMap deleteScene(const QString &sceneId);

    Q_INVOKABLE QVariantMap deleteBeat(const QString &beatId);

    Q_INVOKABLE QVariantMap deleteInteraction(const QString &interactionId);

    Q_INVOKABLE QVariantMap chapterCast(const QString &chapterId);
    Q_INVOKABLE QVariantMap sceneCast(const QString &sceneId);
    Q_INVOKABLE QVariantMap scenePovPersonas(const QString &sceneId);
    Q_INVOKABLE QVariantMap interactionRelations(const QString &interactionId);
    Q_INVOKABLE QVariantMap projectLinks(const QString &projectId);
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
