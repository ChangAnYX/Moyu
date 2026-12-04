#include "storesmoke.h"
#include "service/store/conn/SqliteConnection.h"
#include "service/store/ProjectRepository.h"
#include "service/store/WritingRepository.h"
#include "service/store/StoryRepository.h"
#include "service/store/TimelineRepository.h"
#include "service/store/VersionRepository.h"
#include "service/store/IdeaRepository.h"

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
    if (!check(SqliteConnection::configurePath(path), "configure database path")) return false;
    ProjectRepository projects;
    WritingRepository writing;
    StoryRepository story;
    TimelineRepository timeline;
    VersionRepository versions;
    IdeaRepository ideas;
    QString projectId, volumeId, chapterId, sceneId, personaId, eventId, ideaId;
    qint64 projectCreated = 0;
    {
        if (!check(projects.createProjectWithFirstVolume(
                       {{"title", QStringLiteral("Test project")}, {"sort_order", 0}},
                       {{"title", QStringLiteral("Volume one")}}, projectId, volumeId),
                   "create project and volume")) return false;
        projectCreated = projects.project(projectId).value("created_at_ms").toLongLong();
        if (!check(!projectId.isEmpty() && !volumeId.isEmpty() && projectCreated > 0,
                   "generated ids and timestamps")) return false;
        personaId = story.createPersonaWithCapabilities(projectId,
            {{"profile_kind", QStringLiteral("character")}, {"name", QStringLiteral("Writer")}},
            {{{"name", QStringLiteral("Observation")}}});
        if (!check(!personaId.isEmpty() && story.capabilities(personaId).size() == 1,
                   "persona with capabilities")) return false;
        const QString loreId = story.createLoreEntry(projectId,
            {{"name", QStringLiteral("Place")}});
        const QString relationId = story.createRelation(projectId,
            {{"from_kind", QStringLiteral("character")}, {"from_id", personaId},
             {"to_kind", QStringLiteral("lore")}, {"to_id", loreId},
             {"label", QStringLiteral("Lives in")}});
        if (!check(!relationId.isEmpty(), "create relation")) return false;
        chapterId = writing.createChapter(volumeId,
            {{"title", QStringLiteral("Chapter one")}, {"body", QStringLiteral("First draft")}});
        sceneId = writing.createScene(chapterId,
            {{"title", QStringLiteral("Hallway")}});
        const QString beatId = writing.createBeat(sceneId,
            {{"text", QStringLiteral("Discovery")}});
        if (!check(!beatId.isEmpty() && writing.setChapterCast(chapterId, {personaId})
                   && writing.setSceneCast(sceneId, {personaId}), "writing relationships"))
            return false;
        eventId = timeline.createEventWithEffects(chapterId,
            {{"title", QStringLiteral("Finds a clue")}, {"scene_id", sceneId},
             {"beat_id", beatId}},
            {{{"effect_type", QStringLiteral("character")}, {"target_id", personaId},
              {"payload_json", QStringLiteral("{}")}}});
        if (!check(!eventId.isEmpty() && timeline.effects(eventId).size() == 1,
                   "event and effects")) return false;
        if (!check(!versions.createSnapshot(chapterId, QStringLiteral("Draft"),
                                                   QStringLiteral("human")).isEmpty(),
                   "version snapshot")) return false;
        ideaId = ideas.createIdeaWithTags({{"title", QStringLiteral("Global idea")}},
                                                {QStringLiteral("clue")});
        if (!check(!ideaId.isEmpty() && ideas.tags(ideaId).size() == 1
                   && !ideas.recordUsage(ideaId, projectId,
                                                 QStringLiteral("chapter"), chapterId).isEmpty(),
                   "idea tags and usage")) return false;
        if (!check(projects.setProjectArchived(projectId, true)
                   && projects.project(projectId).value("archived_at_ms").toLongLong() > 0
                   && projects.setProjectArchived(projectId, false)
                   && projects.project(projectId).value("archived_at_ms").isNull(),
                   "archive and restore")) return false;
        if (!check(projects.updateProject(projectId,
                      {{"title", QStringLiteral("Renamed")}})
                   && projects.project(projectId).value("created_at_ms").toLongLong()
                          == projectCreated,
                   "update preserves creation timestamp")) return false;
        if (!check(!projects.updateProject(projectId,
                      {{"created_at_ms", 0}}), "metadata is not caller writable")) return false;
    }
    {
        if (!check(projects.project(projectId).value("title") == QLatin1String("Renamed")
                   && writing.scenes(chapterId).size() == 1
                   && story.capabilities(personaId).size() == 1
                   && timeline.effects(eventId).size() == 1
                   && versions.versions(chapterId).size() == 1,
                   "related records remain available")) return false;
        if (!check(projects.deleteProject(projectId), "delete project")) return false;
        if (!check(projects.project(projectId).isEmpty()
                   && ideas.idea(ideaId).value("project_id").isNull()
                   && ideas.usages(ideaId).isEmpty(),
                   "transactional delete preserves global idea")) return false;
    }
    qInfo() << "SQLite smoke passed";
    return true;
}
