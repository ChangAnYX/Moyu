#include "WritingController.h"

#include "controller/base/EntityRegistration.h"
#include "service/store/WritingRepository.h"

using moyu_generated::Chapter;
using moyu_generated::Scene;
using moyu_generated::SceneBeat;
using moyu_generated::SceneInteraction;

void WritingController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("chapters", "project_id")
        .fields({"id", "project_id", "sort_order", "is_archive",
                 "archived_at_ms", "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"volume_id"}, false, false, true)
        .fields({"title", "summary", "body", "target_word_count", "beats_text",
                 "emotion", "dialogue", "focus", "status_code"}, false, true, true)
        .label("title", tr("章节标题"))
        .label("body", tr("章节正文"))
        .sortFields({"id", "title", "sort_order", "updated_at_ms"})
        .registerAs(repo, "chapters");

    EntityConfigBuilder("scenes", "project_id")
        .fields({"id", "project_id", "sort_order", "is_archive",
                 "archived_at_ms", "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"chapter_id"}, false, false, true)
        .fields({"title", "summary", "goal", "conflict", "outcome", "author_notes",
                 "emotion", "dialogue", "focus"}, false, true, true)
        .label("title", tr("场景标题"))
        .sortFields({"id", "title", "sort_order"})
        .registerAs(repo, "scenes");

    EntityConfigBuilder("scene_beats", "project_id")
        .fields({"id", "project_id", "pov_persona_id",
                 "sort_order", "is_archive", "archived_at_ms", "created_at_ms",
                 "updated_at_ms"}, false, false, true)
        .fields({"chapter_id", "scene_id"}, false, false, true)
        .fields({"text"}, false, true, true)
        .label("text", tr("节拍内容"))
        .sortFields({"id", "sort_order"})
        .registerAs(repo, "scene_beats");

    EntityConfigBuilder("scene_interactions", "project_id")
        .fields({"id", "project_id", "sort_order",
                 "is_archive", "archived_at_ms", "created_at_ms", "updated_at_ms"},
                false, false, true)
        .fields({"chapter_id", "scene_id"}, false, false, true)
        .fields({"summary"}, false, true, true)
        .label("summary", tr("互动说明"))
        .sortFields({"id", "sort_order"})
        .registerAs(repo, "scene_interactions");
}

WritingController::WritingController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent) {}

WritingController::~WritingController() = default;

WritingRepository &WritingController::repository()
{
    if (!m_repository) m_repository = std::make_unique<WritingRepository>(repositoryRuntime());
    return *m_repository;
}

QVariantMap WritingController::createChapter(const QString &volumeId, const QString &title)
{
    try {
        const auto row = repository().createChapter(volumeId, title);
        if (!row) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid volume or title"));
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap WritingController::createScene(const QString &chapterId, const QString &title)
{
    try {
        const auto row = repository().createScene(chapterId, title);
        if (!row) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid chapter or title"));
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap WritingController::createBeat(const QString &sceneId, const QString &text)
{
    try {
        const auto row = repository().createBeat(sceneId, text);
        if (!row) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid scene"));
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap WritingController::createInteraction(const QString &sceneId, const QString &summary)
{
    try {
        const auto row = repository().createInteraction(sceneId, summary);
        if (!row) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid scene"));
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
}

QVariantMap WritingController::deleteChapter(const QString &chapterId)
{ return execute(repository(), &WritingRepository::deleteChapter, &WritingRepository::chapter,
                 chapterId, chapterId); }

QVariantMap WritingController::deleteScene(const QString &sceneId)
{ return execute(repository(), &WritingRepository::deleteScene, &WritingRepository::scene,
                 sceneId, sceneId); }

QVariantMap WritingController::deleteBeat(const QString &beatId)
{ return execute(repository(), &WritingRepository::deleteBeat, &WritingRepository::beat,
                 beatId, beatId); }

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

QVariantMap WritingController::projectLinks(const QString &projectId)
{
    try {
        return reply(ResponseCode::Ok, QVariantMap{
            {QStringLiteral("chapterCast"), rows(repository().projectChapterCast(projectId))},
            {QStringLiteral("sceneCast"), rows(repository().projectSceneCast(projectId))},
            {QStringLiteral("interactionRelations"),
             rows(repository().projectInteractionRelations(projectId))}
        });
    } catch (const std::exception &error) { return failure(error); }
}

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
