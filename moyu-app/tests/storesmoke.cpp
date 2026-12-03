#include "storesmoke.h"
#include "service/store/Store.h"

#include <QDebug>
#include <QTemporaryDir>

namespace {
bool check(bool condition, const char *message)
{
    if (!condition) qWarning() << "SQLite smoke failed:" << message;
    return condition;
}
}

bool runStoreSmoke()
{
    QTemporaryDir directory;
    if (!check(directory.isValid(), "temporary directory")) return false;
    const QString path = directory.filePath(QStringLiteral("moyu.sqlite"));
    QString projectId, volumeId, chapterId, sceneId, personaId, eventId, ideaId;
    qint64 projectCreated = 0;
    {
        Store store;
        if (!check(store.open(path), "open database")) { qWarning() << store.error(); return false; }
        if (!check(store.projects().createProjectWithFirstVolume(
                       {{"title", QStringLiteral("Test project")}, {"sort_order", 0}},
                       {{"title", QStringLiteral("Volume one")}}, projectId, volumeId),
                   "create project and volume")) { qWarning() << store.error(); return false; }
        projectCreated = store.projects().project(projectId).value("created_at_ms").toLongLong();
        if (!check(!projectId.isEmpty() && !volumeId.isEmpty() && projectCreated > 0,
                   "generated ids and timestamps")) return false;
        personaId = store.story().createPersonaWithCapabilities(projectId,
            {{"profile_kind", QStringLiteral("character")}, {"name", QStringLiteral("Writer")}},
            {{{"name", QStringLiteral("Observation")}}});
        if (!check(!personaId.isEmpty() && store.story().capabilities(personaId).size() == 1,
                   "persona with capabilities")) return false;
        const QString loreId = store.story().createLoreEntry(projectId,
            {{"name", QStringLiteral("Place")}});
        const QString relationId = store.story().createRelation(projectId,
            {{"from_kind", QStringLiteral("character")}, {"from_id", personaId},
             {"to_kind", QStringLiteral("lore")}, {"to_id", loreId},
             {"label", QStringLiteral("Lives in")}});
        if (!check(!relationId.isEmpty(), "create relation")) return false;
        chapterId = store.writing().createChapter(volumeId,
            {{"title", QStringLiteral("Chapter one")}, {"body", QStringLiteral("First draft")}});
        sceneId = store.writing().createScene(chapterId,
            {{"title", QStringLiteral("Hallway")}});
        const QString beatId = store.writing().createBeat(sceneId,
            {{"text", QStringLiteral("Discovery")}});
        if (!check(!beatId.isEmpty() && store.writing().setChapterCast(chapterId, {personaId})
                   && store.writing().setSceneCast(sceneId, {personaId}), "writing relationships"))
            return false;
        eventId = store.timeline().createEventWithEffects(chapterId,
            {{"title", QStringLiteral("Finds a clue")}, {"scene_id", sceneId},
             {"beat_id", beatId}},
            {{{"effect_type", QStringLiteral("character")}, {"target_id", personaId},
              {"payload_json", QStringLiteral("{}")}}});
        if (!check(!eventId.isEmpty() && store.timeline().effects(eventId).size() == 1,
                   "event and effects")) return false;
        if (!check(!store.versions().createSnapshot(chapterId, QStringLiteral("Draft"),
                                                   QStringLiteral("human")).isEmpty(),
                   "version snapshot")) return false;
        ideaId = store.ideas().createIdeaWithTags({{"title", QStringLiteral("Global idea")}},
                                                {QStringLiteral("clue")});
        if (!check(!ideaId.isEmpty() && store.ideas().tags(ideaId).size() == 1
                   && !store.ideas().recordUsage(ideaId, projectId,
                                                 QStringLiteral("chapter"), chapterId).isEmpty(),
                   "idea tags and usage")) return false;
        if (!check(store.projects().setProjectArchived(projectId, true)
                   && store.projects().project(projectId).value("archived_at_ms").toLongLong() > 0
                   && store.projects().setProjectArchived(projectId, false)
                   && store.projects().project(projectId).value("archived_at_ms").isNull(),
                   "archive and restore")) return false;
        if (!check(store.projects().updateProject(projectId,
                      {{"title", QStringLiteral("Renamed")}})
                   && store.projects().project(projectId).value("created_at_ms").toLongLong()
                          == projectCreated,
                   "update preserves creation timestamp")) return false;
        if (!check(!store.projects().updateProject(projectId,
                      {{"created_at_ms", 0}}), "metadata is not caller writable")) return false;
    }
    {
        Store store;
        if (!check(store.open(path), "reopen database")) return false;
        if (!check(store.projects().project(projectId).value("title") == QLatin1String("Renamed")
                   && store.writing().scenes(chapterId).size() == 1
                   && store.story().capabilities(personaId).size() == 1
                   && store.timeline().effects(eventId).size() == 1
                   && store.versions().versions(chapterId).size() == 1,
                   "related records survive restart")) return false;
        if (!check(store.projects().deleteProject(projectId), "delete project")) {
            qWarning() << store.error(); return false;
        }
        if (!check(store.projects().project(projectId).isEmpty()
                   && store.ideas().idea(ideaId).value("project_id").isNull()
                   && store.ideas().usages(ideaId).isEmpty(),
                   "transactional delete preserves global idea")) return false;
    }
    qInfo() << "SQLite smoke passed";
    return true;
}
