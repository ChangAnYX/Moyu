#include "WritingController.h"

#include "service/store/WritingRepository.h"

using moyu_generated::Chapter;
using moyu_generated::Scene;
using moyu_generated::SceneBeat;
using moyu_generated::SceneInteraction;

WritingController::WritingController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

WritingController::~WritingController() = default;

WritingRepository &WritingController::repository()
{
    if (!m_repository) m_repository = std::make_unique<WritingRepository>();
    return *m_repository;
}

QVariantMap WritingController::chapters(const QString &projectId, bool includeArchived)
{ return readList(repository(), &WritingRepository::chapters, projectId, includeArchived); }
QVariantMap WritingController::chapter(const QString &chapterId)
{ return readOne(repository(), &WritingRepository::chapter, chapterId); }
QVariantMap WritingController::createChapter(const QVariantMap &fields)
{
    return createOne(repository(), &WritingRepository::createChapter, fields,
                     {"id", "project_id", "volume_id", "title", "summary", "body",
                      "beats_text", "emotion", "dialogue", "focus", "status_code"});
}
QVariantMap WritingController::updateChapter(const QVariantMap &record)
{ return updateOne(repository(), &WritingRepository::chapter, &WritingRepository::updateChapter, record); }
QVariantMap WritingController::setChapterArchived(const QString &chapterId, bool archived)
{ return execute(repository(), &WritingRepository::setChapterArchived, &WritingRepository::chapter,
                 chapterId, chapterId, archived); }
QVariantMap WritingController::deleteChapter(const QString &chapterId)
{ return execute(repository(), &WritingRepository::deleteChapter, &WritingRepository::chapter,
                 chapterId, chapterId); }

QVariantMap WritingController::scenes(const QString &chapterId, bool includeArchived)
{ return readList(repository(), &WritingRepository::scenes, chapterId, includeArchived); }
QVariantMap WritingController::scene(const QString &sceneId)
{ return readOne(repository(), &WritingRepository::scene, sceneId); }
QVariantMap WritingController::createScene(const QVariantMap &fields)
{
    return createOne(repository(), &WritingRepository::createScene, fields,
                     {"id", "project_id", "chapter_id", "title", "summary", "goal",
                      "conflict", "outcome", "author_notes", "emotion", "dialogue", "focus"});
}
QVariantMap WritingController::updateScene(const QVariantMap &record)
{ return updateOne(repository(), &WritingRepository::scene, &WritingRepository::updateScene, record); }
QVariantMap WritingController::setSceneArchived(const QString &sceneId, bool archived)
{ return execute(repository(), &WritingRepository::setSceneArchived, &WritingRepository::scene,
                 sceneId, sceneId, archived); }
QVariantMap WritingController::deleteScene(const QString &sceneId)
{ return execute(repository(), &WritingRepository::deleteScene, &WritingRepository::scene,
                 sceneId, sceneId); }

QVariantMap WritingController::beats(const QString &sceneId, bool includeArchived)
{ return readList(repository(), &WritingRepository::beats, sceneId, includeArchived); }
QVariantMap WritingController::beat(const QString &beatId)
{ return readOne(repository(), &WritingRepository::beat, beatId); }
QVariantMap WritingController::createBeat(const QVariantMap &fields)
{
    return createOne(repository(), &WritingRepository::createBeat, fields,
                     {"id", "project_id", "chapter_id", "scene_id", "text"});
}
QVariantMap WritingController::updateBeat(const QVariantMap &record)
{ return updateOne(repository(), &WritingRepository::beat, &WritingRepository::updateBeat, record); }
QVariantMap WritingController::setBeatArchived(const QString &beatId, bool archived)
{ return execute(repository(), &WritingRepository::setBeatArchived, &WritingRepository::beat,
                 beatId, beatId, archived); }
QVariantMap WritingController::deleteBeat(const QString &beatId)
{ return execute(repository(), &WritingRepository::deleteBeat, &WritingRepository::beat,
                 beatId, beatId); }

QVariantMap WritingController::interactions(const QString &sceneId, bool includeArchived)
{ return readList(repository(), &WritingRepository::interactions, sceneId, includeArchived); }
QVariantMap WritingController::interaction(const QString &interactionId)
{ return readOne(repository(), &WritingRepository::interaction, interactionId); }
QVariantMap WritingController::createInteraction(const QVariantMap &fields)
{
    return createOne(repository(), &WritingRepository::createInteraction, fields,
                     {"id", "project_id", "chapter_id", "scene_id", "summary"});
}
QVariantMap WritingController::updateInteraction(const QVariantMap &record)
{ return updateOne(repository(), &WritingRepository::interaction,
                   &WritingRepository::updateInteraction, record); }
QVariantMap WritingController::setInteractionArchived(const QString &interactionId, bool archived)
{ return execute(repository(), &WritingRepository::setInteractionArchived,
                 &WritingRepository::interaction, interactionId, interactionId, archived); }
QVariantMap WritingController::deleteInteraction(const QString &interactionId)
{ return execute(repository(), &WritingRepository::deleteInteraction,
                 &WritingRepository::interaction, interactionId, interactionId); }

QVariantMap WritingController::chapterCast(const QString &chapterId)
{ return readList(repository(), &WritingRepository::chapterCast, chapterId); }
QVariantMap WritingController::sceneCast(const QString &sceneId)
{ return readList(repository(), &WritingRepository::sceneCast, sceneId); }
QVariantMap WritingController::scenePovPersonas(const QString &sceneId)
{ return readList(repository(), &WritingRepository::scenePovPersonas, sceneId); }
QVariantMap WritingController::interactionRelations(const QString &interactionId)
{ return readList(repository(), &WritingRepository::interactionRelations, interactionId); }

QVariantMap WritingController::setChapterCast(const QString &chapterId, const QStringList &personaIds)
{
    try {
        if (!repository().chapter(chapterId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Chapter not found"));
        if (!repository().setChapterCast(chapterId, personaIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter cast"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().chapterCast(chapterId)));
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::setSceneCast(const QString &sceneId, const QStringList &personaIds)
{
    try {
        if (!repository().scene(sceneId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Scene not found"));
        if (!repository().setSceneCast(sceneId, personaIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid scene cast"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().sceneCast(sceneId)));
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::setScenePovPersonas(const QString &sceneId,
                                                   const QStringList &personaIds)
{
    try {
        if (!repository().scene(sceneId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Scene not found"));
        if (!repository().setScenePovPersonas(sceneId, personaIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid scene viewpoint"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().scenePovPersonas(sceneId)));
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::setInteractionRelations(const QString &interactionId,
                                                        const QStringList &relationIds)
{
    try {
        if (!repository().interaction(interactionId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Interaction not found"));
        if (!repository().setInteractionRelations(interactionId, relationIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid interaction relations"));
        emit changed();
        return reply(ResponseCode::Ok, rows(repository().interactionRelations(interactionId)));
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap WritingController::moveChapter(const QString &chapterId, const QString &volumeId,
                                           int sortOrder)
{
    try {
        if (!repository().chapter(chapterId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Chapter not found"));
        if (!repository().moveChapter(chapterId, volumeId, sortOrder))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter move"));
        emit changed();
        return readOne(repository(), &WritingRepository::chapter, chapterId);
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::reorderChapters(const QString &volumeId, const QStringList &chapterIds)
{
    try {
        if (!repository().reorderChapters(volumeId, chapterIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter order"));
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::applyChapterOrder(const QString &projectId, const QVariantList &order)
{
    try {
        QVector<QPair<QString, QString>> entries;
        entries.reserve(order.size());
        for (const QVariant &entry : order) {
            const QVariantMap row = entry.toMap();
            const QString chapterId = row.value(QStringLiteral("chapter_id")).toString();
            const QString volumeId = row.value(QStringLiteral("volume_id")).toString();
            if (chapterId.isEmpty() || volumeId.isEmpty())
                return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter order entry"));
            entries.append({chapterId, volumeId});
        }
        if (!repository().applyChapterOrder(projectId, entries))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter order"));
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::reorderScenes(const QString &chapterId, const QStringList &sceneIds)
{
    try {
        if (!repository().reorderScenes(chapterId, sceneIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid scene order"));
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) { return failure(error); }
}
QVariantMap WritingController::reorderBeats(const QString &sceneId, const QStringList &beatIds)
{
    try {
        if (!repository().reorderBeats(sceneId, beatIds))
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid beat order"));
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) { return failure(error); }
}
