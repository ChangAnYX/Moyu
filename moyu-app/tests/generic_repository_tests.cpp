#include "controller/base/EntityRegistration.h"
#include "runtime/ApplicationRuntime.h"
#include "service/store/runtime/RepositoryRuntime.h"
#include "service/store/IdeaRepository.h"
#include "service/store/ProjectRepository.h"
#include "service/store/WritingRepository.h"
#include "service/store/TimelineRepository.h"
#include "service/store/VersionRepository.h"
#include "service/store/conn/SqliteConnection.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDebug>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QJsonDocument>

#include <stdexcept>
#include <cstdio>

namespace {
void check(bool condition, const char *message)
{
    if (!condition) throw std::runtime_error(message);
}

template <typename Action>
void expectInvalid(const char *message, Action action)
{
    try {
        action();
    } catch (const std::invalid_argument &) {
        return;
    }
    throw std::runtime_error(message);
}

void seed(const QString &sql, const QVariantList &values)
{
    const QStringList connections = QSqlDatabase::connectionNames();
    check(connections.size() == 1, "Expected one test SQLite connection");
    QSqlQuery query(QSqlDatabase::database(connections.first()));
    check(query.prepare(sql), "Could not prepare test fixture");
    for (const QVariant &value : values) query.addBindValue(value);
    if (!query.exec()) throw std::runtime_error(query.lastError().text().toStdString());
}

QString idOf(const QVariantMap &record)
{
    return record.value(QStringLiteral("id")).toString();
}

void testRepository(GenericRepository &repo, RepositoryRuntime &runtime)
{
    EntityConfigBuilder("projects", "", true)
        .allowCreate()
        .fields({"id", "created_at_ms", "updated_at_ms", "is_archive",
                 "archived_at_ms", "sort_order", "last_opened_at_ms"}, false, false, true)
        .fields({"title"}, true, true, true)
        .sortFields({"id", "title", "sort_order"})
        .registerAs(repo, "projects");

    EntityConfigBuilder("lore_entries", "project_id")
        .allowCreate()
        .fields({"id", "project_id", "created_at_ms", "updated_at_ms",
                 "is_archive", "archived_at_ms"}, false, false, true)
        .fields({"name"}, true, true, true)
        .sortFields({"id", "name"})
        .registerAs(repo, "lore_entries");

    EntityConfigBuilder("chapters", "project_id")
        .fields({"id", "project_id", "volume_id", "title",
                 "created_at_ms", "updated_at_ms", "is_archive",
                 "archived_at_ms"}, false, false, true)
        .sortFields({"id", "title"})
        .registerAs(repo, "chapters");

    EntityConfigBuilder("volumes", "project_id")
        .fields({"id", "project_id", "title", "sort_order", "created_at_ms",
                 "updated_at_ms", "is_archive", "archived_at_ms"}, false, false, true)
        .sortFields({"id", "sort_order"})
        .registerAs(repo, "volumes");

    EntityConfigBuilder("scene_beats", "project_id")
        .fields({"id", "project_id", "chapter_id", "scene_id", "is_archive"},
                false, false, true)
        .fields({"text"}, false, true, true)
        .sortFields({"id"})
        .registerAs(repo, "scene_beats");

    EntityConfigBuilder("scene_interactions", "project_id")
        .fields({"id", "project_id", "chapter_id", "scene_id", "is_archive"},
                false, false, true)
        .fields({"summary"}, false, true, true)
        .sortFields({"id"})
        .registerAs(repo, "scene_interactions");

    EntityConfigBuilder("ideas")
        .allowCreate()
        .fields({"id", "created_at_ms", "updated_at_ms", "is_archive",
                 "archived_at_ms"}, false, false, true)
        .fields({"project_id"}, true, false, true)
        .fields({"title", "category", "content", "type_code", "status_code"},
                true, true, true)
        .sortFields({"id", "title", "created_at_ms"})
        .registerAs(repo, "ideas");

    const QVariantMap first = repo.create(QStringLiteral("projects"),
                                          {{QStringLiteral("title"), QStringLiteral("A")}});
    const QVariantMap second = repo.create(QStringLiteral("projects"),
                                           {{QStringLiteral("title"), QStringLiteral("B")}});
    const QString projectA = idOf(first);
    const QString projectB = idOf(second);
    check(!projectA.isEmpty() && !projectB.isEmpty(), "Project IDs missing");

    ProjectRepository projectRepository(runtime);
    moyu_generated::Project projectInput;
    projectInput.title = QStringLiteral("New novel");
    moyu_generated::Volume volumeInput;
    volumeInput.title = QStringLiteral("First volume");
    moyu_generated::Project createdProject;
    moyu_generated::Volume createdVolume;
    check(projectRepository.createProjectWithFirstVolume(projectInput, volumeInput,
                                                         createdProject, createdVolume),
          "Project and first volume were not created together");
    const QVariantMap createdScope = {{QStringLiteral("project_id"), createdProject.id}};
    check(repo.list(QStringLiteral("volumes"),
                    GenericRepository::ListQuery{.scope = createdScope}).total == 1
              && createdVolume.project_id == createdProject.id
              && createdVolume.outline_text.isEmpty()
              && createdProject.genre.isEmpty()
              && createdProject.theme.isEmpty(),
          "Minimal project and first volume were not created correctly");
    check(projectRepository.markProjectOpened(createdProject.id)
              && !repo.get(QStringLiteral("projects"), createdProject.id)
                      ->value(QStringLiteral("last_opened_at_ms")).isNull(),
          "Project open timestamp was not updated");
    check(projectRepository.deleteProject(createdProject.id),
          "Project deletion failed after first-volume creation");
    const qint64 beforeFailedCreate = repo.list(QStringLiteral("projects"), {}).total;
    volumeInput.title.clear();
    check(!projectRepository.createProjectWithFirstVolume(projectInput, volumeInput,
                                                          createdProject, createdVolume)
              && repo.list(QStringLiteral("projects"), {}).total == beforeFailedCreate,
          "Invalid first volume did not roll back the project");

    const QVariantMap idea = repo.create(QStringLiteral("ideas"),
        {{QStringLiteral("title"), QStringLiteral("Idea")},
         {QStringLiteral("category"), QStringLiteral("Plot")}});
    const QString ideaId = idOf(idea);
    check(idea.value(QStringLiteral("category")) == QLatin1String("Plot"),
          "Idea category was not created");
    const QVariantMap updatedIdea = *repo.update(QStringLiteral("ideas"), ideaId,
        {{QStringLiteral("category"), QStringLiteral("Scene")}});
    check(updatedIdea.value(QStringLiteral("category")) == QLatin1String("Scene"),
          "Idea category was not updated");
    GenericRepository::ListQuery ideaQuery;
    ideaQuery.filters = {{QStringLiteral("category"), GenericRepository::FilterOp::Equal,
                          QStringLiteral("Scene")}};
    check(repo.list(QStringLiteral("ideas"), ideaQuery).total == 1,
          "Idea category filter failed");
    IdeaRepository ideaRepository(runtime);
    moyu_generated::IdeaUsage usage;
    usage.idea_id = ideaId;
    usage.project_id = projectA;
    usage.target_kind = QStringLiteral("chapter");
    usage.target_id = QStringLiteral("chapter-a");
    check(ideaRepository.recordUsage(usage).has_value(), "Idea usage was not recorded");
    check(ideaRepository.deleteIdea(ideaId), "Idea deletion failed");
    check(!repo.get(QStringLiteral("ideas"), ideaId).has_value()
              && ideaRepository.usages(ideaId).isEmpty(),
          "Idea deletion left the idea or usages behind");

    const QVariantMap description = repo.describe(QStringLiteral("projects"));
    const QVariantList fields = description.value(QStringLiteral("fields")).toList();
    bool titleSortable = false;
    bool timestampsSortable = true;
    for (const QVariant &value : fields) {
        const QVariantMap field = value.toMap();
        if (field.value(QStringLiteral("name")) == QLatin1String("title"))
            titleSortable = field.value(QStringLiteral("sortable")).toBool();
        if (field.value(QStringLiteral("name")) == QLatin1String("created_at_ms"))
            timestampsSortable = field.value(QStringLiteral("sortable")).toBool();
    }
    check(titleSortable && !timestampsSortable, "Describe has wrong sort permissions");

    GenericRepository::ListQuery query;
    query.fields = {QStringLiteral("title")};
    query.sort = {{QStringLiteral("title"), Qt::DescendingOrder}};
    auto result = repo.list(QStringLiteral("projects"), query);
    check(result.total == 2 && result.rows.size() == 2, "Initial list/count mismatch");
    check(result.rows.first().size() == 2 && result.rows.first().contains(QStringLiteral("id"))
              && result.rows.first().value(QStringLiteral("title")) == QLatin1String("B"),
          "Projection or allowed sort failed");

    query.sort = {{QStringLiteral("created_at_ms"), Qt::AscendingOrder}};
    expectInvalid("Readable-only sort was accepted", [&] { repo.list(QStringLiteral("projects"), query); });
    query.sort = {{QStringLiteral("genre"), Qt::AscendingOrder}};
    expectInvalid("Hidden sort was accepted", [&] { repo.list(QStringLiteral("projects"), query); });
    query.sort.clear();
    query.fields = {QStringLiteral("genre")};
    expectInvalid("Hidden projection was accepted", [&] { repo.list(QStringLiteral("projects"), query); });
    query.fields.clear();
    query.filters = {{QStringLiteral("genre"), GenericRepository::FilterOp::Equal,
                      QStringLiteral("test")}};
    expectInvalid("Hidden filter was accepted", [&] { repo.list(QStringLiteral("projects"), query); });
    query.filters.clear();

    expectInvalid("System field was creatable", [&] {
        repo.create(QStringLiteral("projects"),
                    {{QStringLiteral("title"), QStringLiteral("C")},
                     {QStringLiteral("created_at_ms"), 1}});
    });
    expectInvalid("Archive field was directly updatable", [&] {
        repo.update(QStringLiteral("projects"), projectA,
                    {{QStringLiteral("is_archive"), 1}});
    });

    const QVariantMap scoped = {{QStringLiteral("project_id"), projectA}};
    const QVariantMap lore = repo.create(QStringLiteral("lore_entries"),
                                         {{QStringLiteral("name"), QStringLiteral("Place")}}, scoped);
    expectInvalid("Unscoped list was accepted", [&] {
        repo.list(QStringLiteral("lore_entries"), {});
    });
    expectInvalid("Unscoped get was accepted", [&] {
        repo.get(QStringLiteral("lore_entries"), idOf(lore));
    });
    expectInvalid("Unscoped create was accepted", [&] {
        repo.create(QStringLiteral("lore_entries"),
                    {{QStringLiteral("name"), QStringLiteral("Other")}});
    });
    expectInvalid("Unscoped update was accepted", [&] {
        repo.update(QStringLiteral("lore_entries"), idOf(lore),
                    {{QStringLiteral("name"), QStringLiteral("Other")}});
    });
    expectInvalid("Scope field was directly updatable", [&] {
        repo.update(QStringLiteral("lore_entries"), idOf(lore),
                    {{QStringLiteral("project_id"), projectB}}, scoped);
    });

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    seed(QStringLiteral("INSERT INTO volumes (id,project_id,title,created_at_ms,updated_at_ms)"
                        " VALUES (?,?,?,?,?)"),
         {QStringLiteral("volume-b"), projectB, QStringLiteral("Other project"), now, now});
    expectInvalid("Cross-project chapter create was accepted", [&] {
        repo.create(QStringLiteral("chapters"),
                    {{QStringLiteral("title"), QStringLiteral("Wrong parent")},
                     {QStringLiteral("volume_id"), QStringLiteral("volume-b")}}, scoped);
    });
    seed(QStringLiteral("INSERT INTO volumes (id,project_id,title,created_at_ms,updated_at_ms)"
                        " VALUES (?,?,?,?,?)"),
         {QStringLiteral("volume-a"), projectA, QStringLiteral("Own project"), now, now});
    seed(QStringLiteral("INSERT INTO chapters"
                        " (id,project_id,volume_id,title,created_at_ms,updated_at_ms)"
                        " VALUES (?,?,?,?,?,?)"),
         {QStringLiteral("chapter-a"), projectA, QStringLiteral("volume-a"),
          QStringLiteral("Chapter"), now, now});
    expectInvalid("Cross-project chapter move was accepted", [&] {
        repo.update(QStringLiteral("chapters"), QStringLiteral("chapter-a"),
                    {{QStringLiteral("volume_id"), QStringLiteral("volume-b")}}, scoped);
    });

    WritingRepository writing(runtime);
    check(!writing.createChapter(QStringLiteral("missing-volume"), QStringLiteral("No parent")),
          "Chapter with missing volume was accepted");
    check(!writing.createChapter(QStringLiteral("volume-a"), QStringLiteral("  ")),
          "Blank chapter title was accepted");
    const auto createdChapter = writing.createChapter(QStringLiteral("volume-a"),
                                                      QStringLiteral("New chapter"));
    check(createdChapter && createdChapter->project_id == projectA
              && createdChapter->volume_id == QStringLiteral("volume-a"),
          "Chapter did not inherit its parent scope");
    const auto createdScene = writing.createScene(createdChapter->id, QStringLiteral("New scene"));
    check(createdScene && createdScene->project_id == projectA
              && createdScene->chapter_id == createdChapter->id,
          "Scene did not inherit its chapter scope");
    const auto createdBeat = writing.createBeat(createdScene->id, QStringLiteral("Beat"));
    const auto createdInteraction = writing.createInteraction(createdScene->id,
                                                               QStringLiteral("Interaction"));
    check(createdBeat && createdBeat->project_id == projectA
              && createdBeat->chapter_id == createdChapter->id
              && createdInteraction && createdInteraction->project_id == projectA,
          "Scene children did not inherit their parent chain");
    const auto updatedBeat = repo.update(QStringLiteral("scene_beats"), createdBeat->id,
        {{QStringLiteral("text"), QStringLiteral("Updated beat")}}, scoped);
    const auto updatedInteraction = repo.update(QStringLiteral("scene_interactions"),
        createdInteraction->id,
        {{QStringLiteral("summary"), QStringLiteral("Updated interaction")}}, scoped);
    check(updatedBeat && updatedBeat->value(QStringLiteral("text")) == QLatin1String("Updated beat")
              && updatedInteraction && updatedInteraction->value(QStringLiteral("summary"))
                  == QLatin1String("Updated interaction"),
          "Generic scene child text updates failed");
    check(!repo.update(QStringLiteral("scene_beats"), QStringLiteral("missing-beat"),
                       {{QStringLiteral("text"), QStringLiteral("Bad")}}, scoped),
          "Missing beat update was accepted");
    expectInvalid("Scene parent was directly updatable", [&] {
        repo.update(QStringLiteral("scene_beats"), createdBeat->id,
                    {{QStringLiteral("scene_id"), createdScene->id}}, scoped);
    });
    expectInvalid("Unscoped scene child update was accepted", [&] {
        repo.update(QStringLiteral("scene_interactions"), createdInteraction->id,
                    {{QStringLiteral("summary"), QStringLiteral("Bad")}});
    });
    seed(QStringLiteral("UPDATE scene_beats SET is_archive=1,archived_at_ms=? WHERE id=?"),
         {now, createdBeat->id});
    check(!repo.update(QStringLiteral("scene_beats"), createdBeat->id,
                       {{QStringLiteral("text"), QStringLiteral("Archived")}}, scoped),
          "Archived beat was updated");
    seed(QStringLiteral("INSERT INTO chapters"
                        " (id,project_id,volume_id,title,created_at_ms,updated_at_ms)"
                        " VALUES (?,?,?,?,?,?)"),
         {QStringLiteral("inconsistent-chapter"), projectA, QStringLiteral("volume-b"),
          QStringLiteral("Invalid chain"), now, now});
    check(!writing.createScene(QStringLiteral("inconsistent-chapter"),
                               QStringLiteral("Must fail")),
          "Cross-project chapter-volume chain was accepted");

    seed(QStringLiteral("INSERT INTO personas (id,project_id,profile_kind,name,"
                        "created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?)"),
         {QStringLiteral("persona-a"), projectA, QStringLiteral("character"),
          QStringLiteral("Alice"), now, now});
    seed(QStringLiteral("INSERT INTO personas (id,project_id,profile_kind,name,"
                        "created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?)"),
         {QStringLiteral("persona-b"), projectB, QStringLiteral("character"),
          QStringLiteral("Bob"), now, now});
    seed(QStringLiteral("INSERT INTO personas (id,project_id,profile_kind,name,"
                        "created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?)"),
         {QStringLiteral("persona-c"), projectA, QStringLiteral("character"),
          QStringLiteral("Carol"), now, now});
    seed(QStringLiteral("INSERT INTO story_relations"
                        " (id,project_id,from_kind,from_id,to_kind,to_id,"
                        "created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?)"),
         {QStringLiteral("relation-a"), projectA, QStringLiteral("character"),
          QStringLiteral("persona-a"), QStringLiteral("character"),
          QStringLiteral("persona-c"), now, now});
    check(writing.projectChapterCast(projectA).isEmpty()
              && writing.projectSceneCast(projectA).isEmpty()
              && writing.projectInteractionRelations(projectA).isEmpty(),
          "Empty project links could not be loaded");
    check(!writing.setChapterCast(createdChapter->id, {QStringLiteral("persona-b")}),
          "Cross-project cast was accepted");
    check(writing.setChapterCast(createdChapter->id,
                                 {QStringLiteral("persona-a"), QStringLiteral("persona-c")})
              && writing.setSceneCast(createdScene->id, {QStringLiteral("persona-a")})
              && writing.setScenePovPersonas(createdScene->id, {QStringLiteral("persona-a")})
              && writing.setInteractionRelations(createdInteraction->id,
                                                 {QStringLiteral("relation-a")}),
          "Writing links could not be saved");
    check(writing.chapterCast(createdChapter->id).size() == 2
              && writing.sceneCast(createdScene->id).size() == 1
              && writing.scenePovPersonas(createdScene->id).size() == 1
              && writing.interactionRelations(createdInteraction->id).size() == 1
              && writing.projectChapterCast(projectA).size() == 2
              && writing.projectSceneCast(projectA).size() == 1
              && writing.projectInteractionRelations(projectA).size() == 1,
          "Saved writing links could not be loaded");
    check(writing.setChapterCast(createdChapter->id,
                                 {QStringLiteral("persona-c"), QStringLiteral("persona-a")})
              && writing.chapterCast(createdChapter->id).first().persona_id
                     == QLatin1String("persona-c"),
          "Writing link order could not be updated");
    check(writing.setInteractionRelations(createdInteraction->id, {})
              && writing.interactionRelations(createdInteraction->id).isEmpty(),
          "Writing links could not be removed");
    TimelineRepository timeline(runtime);
    moyu_generated::ChangeProposal proposal;
    proposal.chapter_id = createdChapter->id;
    proposal.title = QStringLiteral("A clue");
    proposal.effects_json = QStringLiteral(R"json(
        [{"effect_type":"knowledge","target_id":"persona-a",
          "payload_json":"{\"observerId\":\"persona-b\",\"value\":\"knows\"}"}]
    )json");
    check(!timeline.createProposal(proposal),
          "Cross-project knowledge observer was accepted");
    proposal.effects_json = QStringLiteral(
        "[{\"effect_type\":\"character\",\"target_id\":\"persona-b\","
        "\"payload_json\":\"{}\"}]");
    check(!timeline.createProposal(proposal),
          "Cross-project proposal effect was accepted");
    proposal.effects_json = QStringLiteral(
        "[{\"effect_type\":\"character\",\"target_id\":\"persona-a\","
        "\"payload_json\":\"{}\"}]");
    proposal.chapter_id = QStringLiteral("inconsistent-chapter");
    check(!timeline.createProposal(proposal),
          "Timeline accepted an inconsistent chapter-volume project chain");
    proposal.chapter_id = createdChapter->id;
    check(QJsonDocument::fromJson(proposal.effects_json.toUtf8()).isArray(),
          "Proposal effect fixture is not JSON");
    QSqlQuery targetLookup(QSqlDatabase::database(QSqlDatabase::connectionNames().first()));
    check(targetLookup.prepare(QStringLiteral(
              "SELECT 1 FROM personas WHERE id=? AND project_id=? AND is_archive=0")),
          "Could not prepare proposal target lookup");
    targetLookup.addBindValue(QStringLiteral("persona-a"));
    targetLookup.addBindValue(projectA);
    check(targetLookup.exec() && targetLookup.next(), "Proposal target fixture is missing");
    const auto savedProposal = timeline.createProposal(proposal);
    check(savedProposal && savedProposal->project_id == projectA,
          "Proposal did not inherit project scope");
    check(!timeline.updateProposal(savedProposal->id,
                                  {{QStringLiteral("chapter_id"), QStringLiteral("chapter-a")}}),
          "Proposal update changed its parent");
    const auto renamedProposal = timeline.updateProposal(savedProposal->id,
        {{QStringLiteral("title"), QStringLiteral("A stronger clue")}});
    check(renamedProposal && renamedProposal->title == QLatin1String("A stronger clue"),
          "Proposal update failed");
    moyu_generated::StoryEvent overrideEvent;
    overrideEvent.title = QStringLiteral("Overridden title");
    moyu_generated::EventEffect invalidEffect;
    invalidEffect.effect_type = QStringLiteral("character");
    invalidEffect.target_id = QStringLiteral("persona-b");
    invalidEffect.payload_json = QStringLiteral("{}");
    check(!timeline.confirmProposal(savedProposal->id, overrideEvent, {invalidEffect}),
          "Invalid confirmation was accepted");
    const auto confirmed = timeline.confirmProposal(savedProposal->id);
    QSqlQuery proposalLookup(QSqlDatabase::database(QSqlDatabase::connectionNames().first()));
    check(proposalLookup.prepare(QStringLiteral("SELECT 1 FROM change_proposals WHERE id=?")),
          "Could not prepare proposal lookup");
    proposalLookup.addBindValue(savedProposal->id);
    check(proposalLookup.exec(), "Could not query confirmed proposal");
    check(confirmed && !proposalLookup.next() && timeline.effects(confirmed->id).size() == 1,
          "Proposal confirmation did not atomically create event and effects");
    check(timeline.setEventArchived(confirmed->id, true)
              && timeline.eventsWithEffects(projectA).isEmpty(),
          "Archived event leaked into active timeline");

    VersionRepository versions(runtime);
    const auto snapshot = versions.createSnapshot(createdChapter->id,
                                                  QStringLiteral("Draft"),
                                                  QStringLiteral("milestone"));
    check(snapshot && snapshot->project_id == projectA, "Version scope was wrong");
    check(!versions.renameVersion(snapshot->id, QStringLiteral("  ")),
          "Blank version label was accepted");
    const auto renamedVersion = versions.renameVersion(snapshot->id,
                                                       QStringLiteral("First draft"));
    check(renamedVersion && renamedVersion->label == QLatin1String("First draft"),
          "Version rename failed");
    seed(QStringLiteral("UPDATE chapters SET body=? WHERE id=?"),
         {QStringLiteral("Changed body"), createdChapter->id});
    check(versions.restoreVersion(snapshot->id), "Version restore failed");
    auto restored = QSqlQuery(QSqlDatabase::database(QSqlDatabase::connectionNames().first()));
    check(restored.exec(QStringLiteral("SELECT body FROM chapters WHERE id='%1'")
                            .arg(createdChapter->id)) && restored.next()
              && restored.value(0).toString() == snapshot->body,
          "Version restore did not restore chapter body");

    check(repo.setArchived(QStringLiteral("projects"), projectB, true), "Archive failed");
    query.limit = 1;
    result = repo.list(QStringLiteral("projects"), query);
    check(result.total == 1 && result.rows.size() == 1
              && idOf(result.rows.first()) == projectA,
          "Default active-only list/count mismatch");
    query.filters = {{QStringLiteral("is_archive"), GenericRepository::FilterOp::Equal, true}};
    result = repo.list(QStringLiteral("projects"), query);
    check(result.total == 1 && result.rows.size() == 1
              && idOf(result.rows.first()) == projectB,
          "Archived-only filter/count mismatch");
    query.filters = {{QStringLiteral("is_archive"), GenericRepository::FilterOp::Equal, false}};
    result = repo.list(QStringLiteral("projects"), query);
    check(result.total == 1 && result.rows.size() == 1
              && idOf(result.rows.first()) == projectA,
          "Explicit active-only filter/count mismatch");
    query.filters = {{QStringLiteral("is_archive"), GenericRepository::FilterOp::In,
                      QVariantList{false, true}}};
    result = repo.list(QStringLiteral("projects"), query);
    check(result.total == 2 && result.rows.size() == 1,
          "Explicit all-status filter/count mismatch");
}
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    try {
        ApplicationRuntime applicationRuntime;
        RepositoryRuntime repositoryRuntime(applicationRuntime, QStringLiteral(":memory:"));
        {
            GenericRepository repo(repositoryRuntime);
            testRepository(repo, repositoryRuntime);
        }
        qInfo() << "GenericRepository tests passed";
        return 0;
    } catch (const std::exception &error) {
        qCritical() << "GenericRepository tests failed:" << error.what();
        std::fprintf(stderr, "GenericRepository tests failed: %s\n", error.what());
        return 1;
    }
}
