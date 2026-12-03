#include "uisnapshot.h"

#include "application/appcontroller.h"
#include "application/workspacecommands.h"
#include "application/themestore.h"

#include <QDir>
#include <QFile>
#include <QColor>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QImage>
#include <QQuickItem>
#include <QQuickWindow>
#include <QQmlApplicationEngine>
#include <QMetaObject>
#include <QJSValue>
#include <QTest>
#include <QTemporaryDir>
#include <QTimer>
#include <QDebug>
#include <algorithm>
#include <cmath>
#include <memory>
#include <QVector>

namespace {
QQuickItem *findVisualItem(QQuickItem *parent, const QString &name)
{
    if (!parent || !parent->isVisible()) return nullptr;
    if (parent->objectName() == name) return parent;
    for (QQuickItem *child : parent->childItems()) {
        if (QQuickItem *found = findVisualItem(child, name)) return found;
    }
    return nullptr;
}

struct SmokeState {
    QString directory;
    QString referenceSummaryBeforeDialog;
    int *exitCode = nullptr;
    int stage = 0;
    int outlineRowsBeforeCollapse = 0;
    int waitTicks = 0;
    int stableTicks = 0;
    qreal dockWidthBeforeResize = 0;
    QString waitingName;
    QRectF waitingRect;
    bool passed = true;
};
}

bool runModelSmoke(AppController &controller)
{
    bool passed = true;
    const auto check = [&passed](bool condition, const char *description) {
        if (!condition) {
            passed = false;
            qWarning() << "Model smoke failed:" << description;
        }
    };

    QTemporaryDir themeDirectory;
    check(themeDirectory.isValid(), "theme test directory exists");
    if (themeDirectory.isValid()) {
        const QString path = themeDirectory.filePath(QStringLiteral("theme.json"));
        ThemeStore theme(path);
        check(theme.config().value(QStringLiteral("themeId")).toString() == QLatin1String("dark"),
              "theme defaults to dark");
        check(theme.config().value(QStringLiteral("schemaVersion")).toInt() == 3,
              "theme uses the current schema");
        check(theme.setMetric(QStringLiteral("designKit"), QStringLiteral("panelRadius"), 13)
                  && theme.setMetric(QStringLiteral("designKit"), QStringLiteral("controlRadius"), 6)
                  && theme.setThemeId(QStringLiteral("light"))
                  && theme.setColor(QStringLiteral("designKit"), QStringLiteral("accentSurface"),
                                    QStringLiteral("#ABCDEF"))
                  && theme.setColor(QStringLiteral("app"),
                                    QStringLiteral("timelineEventSurface"),
                                    QStringLiteral("#123456"))
                  && theme.setMetric(QStringLiteral("designKit"),
                                     QStringLiteral("motionFast"), 120)
                  && theme.flush(),
              "theme writes radii, palette and overrides");
        check(!theme.setMetric(QStringLiteral("designKit"), QStringLiteral("panelRadius"), -1)
                  && !theme.setMetric(QStringLiteral("designKit"), QStringLiteral("controlRadius"), 33)
                  && !theme.setColor(QStringLiteral("designKit"), QStringLiteral("unknown"),
                              QStringLiteral("#123456"))
                  && !theme.setColor(QStringLiteral("designKit"), QStringLiteral("accentSurface"),
                                     QStringLiteral("invalid"))
                  && !theme.setMetric(QStringLiteral("designKit"),
                                      QStringLiteral("buttonHeight"), 42)
                  && !theme.setMetric(QStringLiteral("app"),
                                      QStringLiteral("fontScalePercent"), 10),
              "theme rejects invalid overrides");
        ThemeStore restored(path);
        const QVariantMap saved = restored.config();
        check(saved.value(QStringLiteral("schemaVersion")).toInt() == 3
                  && !saved.contains(QStringLiteral("cornerRadius"))
                  && !saved.contains(QStringLiteral("styleId"))
                  && saved.value(QStringLiteral("themeId")).toString() == QLatin1String("light")
                  && saved.value(QStringLiteral("designKit")).toMap()
                         .value(QStringLiteral("colors")).toMap()
                         .value(QStringLiteral("accentSurface")).toString() == QLatin1String("#abcdef")
                  && saved.value(QStringLiteral("app")).toMap()
                         .value(QStringLiteral("colors")).toMap()
                         .value(QStringLiteral("timelineEventSurface")).toString()
                         == QLatin1String("#123456")
                  && saved.value(QStringLiteral("designKit")).toMap()
                         .value(QStringLiteral("metrics")).toMap()
                         .value(QStringLiteral("panelRadius")).toInt() == 13
                  && saved.value(QStringLiteral("designKit")).toMap()
                         .value(QStringLiteral("metrics")).toMap()
                         .value(QStringLiteral("controlRadius")).toInt() == 6
                  && saved.value(QStringLiteral("designKit")).toMap()
                         .value(QStringLiteral("metrics")).toMap()
                         .value(QStringLiteral("motionFast")).toInt() == 120,
              "theme persists across a restart");
        restored.resetColors();
        check(restored.config().value(QStringLiteral("designKit")).toMap()
                  .value(QStringLiteral("colors")).toMap().isEmpty()
                  && restored.config().value(QStringLiteral("app")).toMap()
                         .value(QStringLiteral("colors")).toMap().isEmpty()
                  && restored.config().value(QStringLiteral("designKit")).toMap()
                         .value(QStringLiteral("metrics")).toMap()
                         .value(QStringLiteral("panelRadius")).toInt() == 13,
              "reset colors keeps metric overrides");
        restored.resetOverrides();
        check(restored.config().value(QStringLiteral("designKit")).toMap()
                  .value(QStringLiteral("metrics")).toMap().isEmpty()
                  && restored.config().value(QStringLiteral("themeId")).toString() == QLatin1String("light"),
              "reset overrides keeps theme selection");
        check(restored.flush(), "reset overrides are persisted");

        QFile partial(path);
        const bool opened = partial.open(QIODevice::WriteOnly | QIODevice::Truncate);
        check(opened, "partial theme test file opens");
        if (opened) {
            partial.write(R"({"schemaVersion":3,"designKit":{"colors":{"neutralText":"#123456","unknown":"#ffffff"},"metrics":{"motionNormal":180,"buttonHeight":39}}})");
            partial.close();
            ThemeStore fallback(path);
            const QVariantMap loaded = fallback.config();
            check(loaded.value(QStringLiteral("themeId")).toString() == QLatin1String("dark")
                      && loaded.value(QStringLiteral("designKit")).toMap()
                             .value(QStringLiteral("colors")).toMap().size() == 1
                      && loaded.value(QStringLiteral("designKit")).toMap()
                             .value(QStringLiteral("metrics")).toMap()
                             .value(QStringLiteral("motionNormal")).toInt() == 180
                      && !loaded.value(QStringLiteral("designKit")).toMap()
                              .value(QStringLiteral("metrics")).toMap()
                              .contains(QStringLiteral("buttonHeight")),
                  "partial theme falls back to defaults and ignores unknown tokens");
        }
        QFile oldVersion(path);
        const bool oldVersionOpened = oldVersion.open(QIODevice::WriteOnly | QIODevice::Truncate);
        check(oldVersionOpened, "old theme test file opens");
        if (oldVersionOpened) {
            oldVersion.write(R"({"schemaVersion":2,"themeId":"light"})");
            oldVersion.close();
            ThemeStore rejectedVersion(path);
            check(!rejectedVersion.error().isEmpty()
                      && rejectedVersion.config().value(QStringLiteral("themeId")).toString()
                             == QLatin1String("dark")
                      && rejectedVersion.setThemeId(QStringLiteral("light"))
                      && !rejectedVersion.flush(),
                  "old theme version is not read or overwritten");
        }
        QFile invalid(path);
        const bool invalidOpened = invalid.open(QIODevice::WriteOnly | QIODevice::Truncate);
        check(invalidOpened, "invalid theme test file opens");
        if (invalidOpened) {
            invalid.write("{not-json");
            invalid.close();
            ThemeStore rejected(path);
            check(!rejected.error().isEmpty()
                      && rejected.config().value(QStringLiteral("themeId")).toString()
                             == QLatin1String("dark")
                      && rejected.setThemeId(QStringLiteral("light")) && !rejected.flush(),
                  "invalid theme falls back without overwriting the user file");
            check(invalid.open(QIODevice::ReadOnly) && invalid.readAll() == "{not-json",
                  "invalid theme contents remain intact");
        }
    }

    AppController navigation;
    WorkspaceCommands commands(navigation);
    check(!commands.canGoBack(), "navigation starts without history");
    check(commands.executeCommand(QStringLiteral("nav.setting"))
              && navigation.module() == QStringLiteral("setting") && commands.canGoBack(),
          "command center opens a module and records history");
    commands.goBack();
    check(navigation.module() == QStringLiteral("project") && !commands.canGoBack(),
          "back returns to the previous module without recording a loop");
    commands.executeCommand(QStringLiteral("nav.setting"));
    commands.revertFailedNavigation(AppController::ProjectModule);
    check(navigation.module() == QStringLiteral("project") && !commands.canGoBack(),
          "failed navigation leaves no entry in back history");
    commands.setQuery(QStringLiteral("章节"));
    check(commands.results().size() == 1
              && commands.results().first().toMap().value(QStringLiteral("id"))
                     == QStringLiteral("nav.chapter"),
          "command search filters in C++");

    check(controller.chapterById("ch1").value("volumeId").toString() == "v1",
          "seed chapter has a stable volume ID");
    AppController demoStory;
    demoStory.selectProject(QStringLiteral("p-demo"));
    const QVariantList demoEvents = demoStory.storyEvents();
    const QVariantMap dashboard = demoStory.dashboardData();
    check(dashboard.value("chapters").toList().size() == 9
              && dashboard.value("eventCount").toInt() == 8
              && dashboard.value("sceneCount").toInt() > 0
              && dashboard.value("crossingCount").toInt() > 0,
          "dashboard derives chapter, event, scene, and crossing counts");
    const QString ideaId = demoStory.saveIdea({{"title", QStringLiteral("全局测试灵感")},
        {"content", QStringLiteral("跨项目记录")}, {"type", QStringLiteral("情节")},
        {"tags", QStringLiteral("伏笔, 转折")}});
    demoStory.selectProject(QStringLiteral("p2"));
    check(!ideaId.isEmpty() && demoStory.ideaById(ideaId).value("title") == QStringLiteral("全局测试灵感")
              && demoStory.ideaById(ideaId).value("tags").toStringList().size() == 2,
          "ideas remain global across project switches");
    check(demoStory.removeIdea(ideaId) && demoStory.ideaById(ideaId).isEmpty(),
          "idea deletion removes the global record");
    demoStory.selectProject(QStringLiteral("p-demo"));
    check(demoStory.currentProjectId() == QStringLiteral("p-demo")
              && demoEvents.size() == 8
              && demoStory.scenesForChapter("ch1").size() == 2
              && demoStory.changeProposals("ch1").size() == 1
              && demoStory.chapterById("ch4").value("events").toList().isEmpty(),
          "demo workspace has anchored events, a pending candidate, and an unchanged chapter");
    const QVariantMap firstDemoEvent = demoEvents.isEmpty() ? QVariantMap{} : demoEvents.first().toMap();
    const QVariantMap demoBefore{{"chapterId", "ch1"}, {"sceneId", firstDemoEvent.value("sceneId")},
                                 {"beatId", firstDemoEvent.value("beatId")},
                                 {"order", firstDemoEvent.value("order")}, {"side", "before"}};
    const QVariantMap demoAfter{{"chapterId", "ch1"}, {"sceneId", firstDemoEvent.value("sceneId")},
                                {"beatId", firstDemoEvent.value("beatId")},
                                {"order", firstDemoEvent.value("order")}, {"side", "after"}};
    check(demoStory.characterState("ling", demoBefore).value("displayName") == QStringLiteral("无名少女")
              && demoStory.characterState("ling", demoAfter).value("displayName") == QStringLiteral("霜")
              && demoStory.eventChanges("ch1", firstDemoEvent.value("id").toString()).size() >= 5,
          "demo event resolves an actual before-after character change and ledger diff");
    const QVariantMap demoLatest{{"chapterId", "__latest__"}};
    check(demoStory.relationState("rel-ling-xavier", demoLatest).value("active").toBool()
              && !demoStory.relationState("rel-ling-xavier-info", demoLatest).value("active").toBool()
              && demoStory.itemState("item-nameplate", demoLatest).value("ownerId") == QStringLiteral("ling")
              && demoStory.characterState("ling", demoLatest).value("abilityStates").toMap()
                     .value("cap-ling-frequency").toBool(),
          "demo latest state includes an active ally, ended parallel relation, item, and skill");
    const QVariantMap progression = demoStory.characterProgression("ling");
    const QVariantList progressionEvents = progression.value("events").toList();
    check(progressionEvents.size() == demoStory.storyEvents("character", "ling").size()
              && progression.value("startState").toMap()
                     == demoStory.characterState("ling", {{"chapterId", "__start__"}})
              && progression.value("latestState").toMap() == demoStory.characterState("ling", demoLatest),
          "character progression contains filtered events and endpoint states");
    for (const QVariant &value : progressionEvents) {
        const QVariantMap event = value.toMap();
        const QVariantMap point{{"chapterId", event.value("chapterId")},
                                {"sceneId", event.value("sceneId")},
                                {"beatId", event.value("beatId")},
                                {"order", event.value("order")}};
        QVariantMap before = point;
        before.insert("side", "before");
        QVariantMap after = point;
        after.insert("side", "after");
        check(event.value("beforeState").toMap() == demoStory.characterState("ling", before)
                  && event.value("afterState").toMap() == demoStory.characterState("ling", after),
              "character progression event states match point-in-time states");
    }
    check(controller.currentProjectId() == QStringLiteral("p1") && controller.storyEvents().isEmpty(),
          "demo data does not change the original project");
    check(controller.volumeChapterCount("v1") == 4, "seed volume count");
    const QString originalBody = controller.chapterById("ch2").value("body").toString();
    const QString versionedBody = controller.chapterById("ch1").value("body").toString();
    const QString versionedCast = controller.chapterById("ch1").value("cast").toString();
    controller.setSelectedChapterId("ch2");
    controller.setChapterStatus(QStringLiteral("待审阅"));

    check(controller.moveChapter("ch2", "v1", "ch1", false), "same-volume before move");
    check(controller.chapterAt(0).value("id").toString() == "ch2"
              && controller.chapterById("ch2").value("number").toInt() == 1,
          "same-volume order and global number");
    check(controller.moveChapter("ch2", "v2", "ch5", false), "cross-volume before move");
    check(controller.chapterById("ch2").value("volumeId").toString() == "v2"
              && controller.chapterAt(3).value("id").toString() == "ch2"
              && controller.volumeChapterCount("v1") == 3,
          "cross-volume placement and count");
    check(controller.moveChapter("ch2", "v3", {}, true), "append to another volume");
    check(controller.chapterById("ch2").value("number").toInt() == 9
              && controller.volumeChapterCount("v3") == 2,
          "append after target volume's final chapter");
    check(!controller.moveChapter("ch2", "v3", "ch2", true), "self-drop is a no-op");

    check(controller.moveChapter("ch2", "v2", "ch5", true), "cross-volume after move");
    check(controller.chapterAt(4).value("id").toString() == "ch2",
          "after insertion lands after its anchor");
    check(controller.undoChapterMove(), "after insertion can be undone");

    controller.updateChapterField("title", QStringLiteral("移动后改名"));
    check(controller.undoChapterMove()
              && controller.chapterById("ch2").value("volumeId").toString() == "v2",
          "first undo restores prior volume");
    check(controller.undoChapterMove()
              && controller.chapterById("ch2").value("volumeId").toString() == "v1"
              && controller.chapterAt(0).value("id").toString() == "ch2",
          "second undo restores prior position");
    check(controller.undoChapterMove()
              && controller.chapterAt(1).value("id").toString() == "ch2",
          "third undo restores original position");
    check(!controller.canUndoChapterMove() && !controller.undoChapterMove(),
          "empty undo stack is disabled");
    check(controller.chapterById("ch2").value("title").toString()
                  == QStringLiteral("移动后改名")
              && controller.chapterById("ch2").value("body").toString() == originalBody
              && controller.chapterById("ch2").value("status").toString()
                  == QStringLiteral("待审阅"),
          "undo does not roll back title, body, or status");

    check(controller.moveChapter("ch1", "v2", "ch5", false), "move versioned chapter");
    controller.requestReader("ch4");
    controller.stepReader(1);
    check(controller.readerChapterId() == "ch1", "reader follows moved order");
    controller.stepReader(1);
    check(controller.readerChapterId() == "ch5", "reader advances after moved chapter");
    controller.setSelectedChapterId("ch1");
    check(controller.versionCount() == 2
              && controller.chapterById("ch1").value("body").toString() == versionedBody
              && controller.chapterById("ch1").value("cast").toString() == versionedCast,
          "body, cast, and versions remain attached to chapter ID");
    controller.selectProject("p2");
    check(!controller.canUndoChapterMove(), "another project's history is isolated");
    controller.selectProject("p1");
    check(controller.canUndoChapterMove() && controller.undoChapterMove(),
          "project switch preserves current project's undo stack");

    const QString emptyVolumeId = controller.createVolume();
    check(controller.volumeChapterCount(emptyVolumeId) == 0, "new volume starts empty");
    check(controller.moveChapter("ch2", emptyVolumeId, {}, true)
              && controller.volumeChapterCount(emptyVolumeId) == 1,
          "empty volume accepts a chapter");
    check(controller.undoChapterMove() && controller.volumeChapterCount(emptyVolumeId) == 0,
          "undo restores the empty volume");

    controller.submitForm("chapter", {{"title", "New chapter"}, {"summary", ""}}, "v1");
    const QString newChapterId = controller.selectedChapterId();
    check(controller.chapterById(newChapterId).value("volumeId").toString() == "v1"
              && controller.chapterById(newChapterId).value("body").toString().isEmpty()
              && controller.chapterAt(4).value("id").toString() == newChapterId
              && controller.chapterById(newChapterId).value("number").toInt() == 5
              && controller.chapterById("ch5").value("number").toInt() == 6,
          "new chapter joins its volume with continuous numbering");

    AppController review;
    const QString initialBody = review.chapterBody();
    review.updateChapterBody(initialBody + QStringLiteral("\n新增段落"));
    QTest::qWait(1100);
    check(review.selectedVersionCount() == 3
              && review.versionAt(0).value("kind").toString() == "auto",
          "pause records one automatic version");
    const QString autoId = review.versionAt(0).value("id").toString();
    review.updateChapterBody(initialBody + QStringLiteral("\n新增段落\n继续修改"));
    QTest::qWait(1100);
    check(review.selectedVersionCount() == 3
              && review.versionAt(0).value("id").toString() == autoId
              && review.versionAt(0).value("body").toString().endsWith(
                  QStringLiteral("继续修改")),
          "nearby automatic edits merge without losing the latest text");

    review.addVersion(QStringLiteral("手动节点"));
    check(review.selectedVersionCount() == 4
              && review.versionAt(0).value("kind").toString() == "milestone",
          "manual milestone can duplicate the latest body");
    review.setImportantVersionsOnly(true);
    check(review.visibleVersions()->rowCount() == 2,
          "important filter shows only milestone versions");
    review.selectVersionForComparison(QStringLiteral("v1"), true);
    review.selectVersionForComparison(review.versionAt(0).value("id").toString(), false);
    review.setImportantVersionsOnly(false);
    check(review.comparisonLeftId() == QStringLiteral("v1")
              && review.comparisonRightId() == review.versionAt(0).value("id").toString(),
          "filter changes preserve comparison selection");
    review.compareSelectedVersions();
    for (int attempt = 0; attempt < 100 && !review.comparisonReady(); ++attempt)
        QTest::qWait(20);
    bool foundAddition = false;
    auto *diff = review.versionDiffRows();
    for (int row = 0; row < diff->rowCount(); ++row) {
        const QVariantMap item = diff->index(row, 0).data(MapListModel::RecordRole).toMap();
        foundAddition |= item.value("rightKind").toString() == "added";
    }
    check(review.comparisonReady() && foundAddition,
          "paragraph comparison preserves text and marks additions");

    review.selectVersionForComparison(review.versionAt(0).value("id").toString(), true);
    review.selectVersionForComparison(QStringLiteral("v1"), false);
    review.compareSelectedVersions();
    for (int attempt = 0; attempt < 100 && !review.comparisonReady(); ++attempt)
        QTest::qWait(20);
    bool foundDeletion = false;
    for (int row = 0; row < diff->rowCount(); ++row) {
        const QVariantMap item = diff->index(row, 0).data(MapListModel::RecordRole).toMap();
        foundDeletion |= item.value("leftKind").toString() == "removed";
    }
    check(review.comparisonReady() && foundDeletion,
          "reverse comparison marks removed paragraphs");

    review.compareLatestVersions();
    for (int attempt = 0; attempt < 100 && !review.comparisonReady(); ++attempt)
        QTest::qWait(20);
    check(review.comparisonReady()
              && review.comparisonLeftId() == autoId
              && review.comparisonMessage().contains(QStringLiteral("相同")),
          "latest comparison selects the newest two records");
    const int beforeRestore = review.selectedVersionCount();
    review.restoreVersion(QStringLiteral("v1"));
    QTest::qWait(1100);
    check(review.chapterBody() == initialBody
              && review.selectedVersionCount() == beforeRestore + 2
              && review.versionAt(0).value("title").toString().startsWith(
                  QStringLiteral("恢复："))
              && !review.versionById(QStringLiteral("v1")).isEmpty(),
          "restore preserves prior body and retains version history");
    review.submitForm(QStringLiteral("rename-version"),
                      {{QStringLiteral("label"), QStringLiteral("命名的自动记录")}}, autoId);
    check(review.versionById(autoId).value("kind").toString() == "milestone",
          "naming a version marks it important without changing its body");
    review.setChapterStatus(QStringLiteral("待审阅"));
    check(review.chapterStatus() == QStringLiteral("待审阅")
              && review.reviewCount() == 1 && review.draftCount() == 8,
          "manual chapter status updates review statistics");
    const int projectVersionCount = review.versionCount();
    review.selectProject(QStringLiteral("p2"));
    check(review.versionCount() == 0 && review.selectedVersionCount() == 0,
          "versions are isolated between projects");
    review.selectProject(QStringLiteral("p1"));
    check(review.versionCount() == projectVersionCount,
          "project switch restores version history");
    review.setSelectedChapterId(QStringLiteral("ch2"));
    review.updateChapterBody(QStringLiteral("切换前未停顿的正文"));
    review.setSelectedChapterId(QStringLiteral("ch1"));
    review.setSelectedChapterId(QStringLiteral("ch2"));
    check(review.chapterBody() == QStringLiteral("切换前未停顿的正文")
              && review.selectedVersionCount() == 1,
          "switching chapters commits pending text and its version");
    review.selectVersionForComparison(review.versionAt(0).value("id").toString(), true);
    review.setSelectedChapterId(QStringLiteral("ch1"));
    check(review.comparisonLeftId().isEmpty() && !review.comparisonReady()
              && review.versionDiffRows()->rowCount() == 0,
          "comparison state does not leak to another chapter");

    AppController dialogs;
    check(dialogs.chapterById("ch1").value("castIds").toList().size() == 2,
          "seed cast uses stable profile IDs");
    dialogs.requestCastDialog("ch1");
    dialogs.beginNewNpc();
    dialogs.setCastNpcField("title", QStringLiteral("引路人"));
    dialogs.setCastNpcField("role", QStringLiteral("向导"));
    dialogs.setCastNpcField("intro", QStringLiteral("掌握旧通道入口"));
    dialogs.setCastNpcField("appearance", QStringLiteral("银色披风"));
    check(dialogs.addCastNpc(), "NPC can be added to dialog draft");
    const QString npcId = dialogs.castDialog().value("previewId").toString();
    check(dialogs.chapterById("ch1").value("castIds").toList().size() == 2,
          "NPC creation does not commit before confirmation");
    dialogs.discardCastDialog();
    dialogs.requestCastDialog("ch1");
    const int initialCastCount = dialogs.castDialog().value("selectedCount").toInt();
    dialogs.setCastSearch(QStringLiteral("义肢"));
    check(dialogs.castChoices()->rowCount() == 1
              && dialogs.castDialog().value("selectedCount").toInt() == initialCastCount,
          "cast search matches full profile without clearing hidden selections");
    dialogs.previewCastChoice("xavier");
    check(dialogs.castDialog().value("selectedCount").toInt() == initialCastCount,
          "cast preview does not toggle selection");
    dialogs.setCastSearch({});
    dialogs.setCastFilter("npc");
    check(dialogs.castChoices()->rowCount() == 0, "cancel discards new NPC");
    dialogs.beginNewNpc();
    dialogs.setCastNpcField("title", QStringLiteral("引路人"));
    dialogs.setCastNpcField("intro", QStringLiteral("掌握旧通道入口"));
    dialogs.setCastNpcField("appearance", QStringLiteral("银色披风"));
    check(dialogs.addCastNpc() && dialogs.confirmCastDialog(), "NPC draft commits once");
    const QString sharedNpcId = dialogs.chapterById("ch1").value("castIds").toList().last().toString();
    check(sharedNpcId != npcId && dialogs.chapterById("ch1").value("cast").toString().contains(
              QStringLiteral("引路人")), "committed cast summary resolves NPC ID");
    const QString npcSceneId = dialogs.addScene("ch1");
    const QVariantList sceneChoices = dialogs.sceneCastChoices("ch1", npcSceneId);
    const bool offersNpc = std::any_of(sceneChoices.cbegin(), sceneChoices.cend(), [&sharedNpcId](const QVariant &choice) {
        const QVariantMap person = choice.toMap();
        return person.value("id").toString() == sharedNpcId && person.value("type").toString() == "npc";
    });
    check(offersNpc, "scene cast includes temporary characters selected for the chapter");
    dialogs.toggleSceneCast("ch1", npcSceneId, sharedNpcId, true);
    check(dialogs.scenesForChapter("ch1").last().toMap().value("castIds").toList().contains(sharedNpcId),
          "scene cast accepts a chapter temporary character");
    dialogs.requestCastDialog("ch5");
    dialogs.toggleCastChoice(sharedNpcId, true);
    check(dialogs.confirmCastDialog(), "second chapter reuses project NPC");
    dialogs.requestCastDialog("ch1");
    dialogs.previewCastChoice(sharedNpcId);
    check(dialogs.castDialog().value("usage").toInt() == 2,
          "shared NPC usage counts both chapters");
    dialogs.discardCastDialog();
    dialogs.setModule("chapter");
    dialogs.setSelectedChapterId("ch1");
    dialogs.requestReferenceDialog();
    dialogs.setReferenceFilter("npc");
    dialogs.setReferenceScope("v1");
    check(dialogs.referenceChoices()->rowCount() == 1
              && dialogs.referenceDialog().value("selectedCount").toInt() > 0,
          "cast NPC is a default AI reference in its first volume");
    const QString npcReferenceId = dialogs.referenceChoices()->index(0, 0)
        .data(MapListModel::RecordRole).toMap().value("id").toString();
    dialogs.setReferenceScope("v2");
    check(dialogs.referenceChoices()->rowCount() == 0,
          "earlier writing context excludes later NPC appearances");
    dialogs.discardReferenceDialog();
    dialogs.setSelectedChapterId("ch5");
    dialogs.requestReferenceDialog();
    dialogs.setReferenceFilter("npc");
    dialogs.setReferenceScope("v1");
    const bool earlierUsageVisible = dialogs.referenceChoices()->rowCount() == 1
        && dialogs.referenceChoices()->index(0, 0)
               .data(MapListModel::RecordRole).toMap().value("id").toString() == npcReferenceId;
    dialogs.setReferenceScope("v2");
    check(earlierUsageVisible && dialogs.referenceChoices()->rowCount() == 1,
          "later writing context sees shared NPC use in both earlier and current volumes");
    dialogs.discardReferenceDialog();
    dialogs.requestCastDialog("ch1");
    dialogs.previewCastChoice(sharedNpcId);
    dialogs.setCastNpcField("intro", QStringLiteral("未提交的修改"));
    dialogs.promoteCastNpc();
    dialogs.discardCastDialog();
    dialogs.requestCastDialog("ch5");
    dialogs.previewCastChoice(sharedNpcId);
    check(dialogs.castDialog().value("previewKind").toString() == "npc"
              && dialogs.castDialog().value("preview").toMap().value("intro").toString()
                     == QStringLiteral("掌握旧通道入口"),
          "cancel discards edits and promotion across chapters");
    dialogs.setCastNpcField("intro", QStringLiteral("新路线的见证者"));
    check(dialogs.confirmCastDialog(), "shared NPC edit commits");
    dialogs.requestCastDialog("ch1");
    dialogs.previewCastChoice(sharedNpcId);
    check(dialogs.castDialog().value("preview").toMap().value("intro").toString()
              == QStringLiteral("新路线的见证者"), "shared NPC edit reaches other chapter");
    dialogs.removeCastChoiceFromChapter();
    check(dialogs.confirmCastDialog()
              && !dialogs.chapterById("ch1").value("castIds").toList().contains(sharedNpcId)
              && dialogs.chapterById("ch5").value("castIds").toList().contains(sharedNpcId),
          "remove from chapter leaves shared NPC and other chapters intact");
    dialogs.requestCastDialog("ch1");
    dialogs.toggleCastChoice(sharedNpcId, true);
    dialogs.previewCastChoice(sharedNpcId);
    dialogs.promoteCastNpc();
    const QString promotedId = dialogs.castDialog().value("previewId").toString();
    check(dialogs.confirmCastDialog(), "NPC promotion commits");
    check(dialogs.chapterById("ch1").value("castIds").toList().contains(promotedId)
              && dialogs.chapterById("ch5").value("castIds").toList().contains(promotedId)
              && !dialogs.chapterById("ch1").value("castIds").toList().contains(sharedNpcId)
              && dialogs.characterById(promotedId).value("background").toString()
                     == QStringLiteral("新路线的见证者")
              && dialogs.characterById(promotedId).value("appearance").toString()
                     == QStringLiteral("银色披风"),
          "promotion migrates all references and preserves details");
    dialogs.updateCharacterField(promotedId, "name", QStringLiteral("银披风"));
    check(dialogs.chapterById("ch5").value("cast").toString().contains(QStringLiteral("银披风")),
          "renaming a profile refreshes cast summaries");
    dialogs.selectProject("p2");
    dialogs.setModule("project");
    dialogs.requestReferenceDialog();
    bool foundOtherProjectPerson = false;
    for (int row = 0; row < dialogs.referenceChoices()->rowCount(); ++row)
        foundOtherProjectPerson |= dialogs.referenceChoices()->index(row, 0)
            .data(MapListModel::RecordRole).toMap().value("title").toString().contains(
                QStringLiteral("银披风"));
    check(!foundOtherProjectPerson, "reference inventory excludes other projects");
    dialogs.discardReferenceDialog();
    dialogs.selectProject("p1");

    dialogs.setModule("chapter");
    dialogs.setSelectedChapterId("ch1");
    dialogs.updateChapterBody(QStringLiteral("第一段\n\n第二段\n\n第三段\n\n第四段"));
    dialogs.setSelectedChapterId("ch2");
    dialogs.requestReferenceDialog();
    const int initialRefs = dialogs.referenceDialog().value("selectedCount").toInt();
    dialogs.previewReferenceChoice("chapter-body:ch1");
    check(dialogs.referenceDialog().value("selectedCount").toInt() == initialRefs,
          "preview does not select a reference");
    const int fullWords = dialogs.referenceDialog().value("wordCount").toInt();
    dialogs.setReferenceBodyMode("tail");
    check(dialogs.referenceDialog().value("previewText").toString()
                  == QStringLiteral("第二段\n\n第三段\n\n第四段")
              && dialogs.referenceDialog().value("wordCount").toInt() < fullWords,
          "tail mode previews and counts only the final three paragraphs");
    dialogs.setReferenceSearch(QStringLiteral("神经直连型义肢"));
    check(dialogs.referenceChoices()->rowCount() > 0,
          "full-text search finds terms beyond truncated list preview");
    dialogs.setReferenceSearch({});
    dialogs.setReferenceFilter("body");
    dialogs.setReferenceScope("v2");
    const int selectedBeforeFilter = dialogs.referenceDialog().value("selectedCount").toInt();
    dialogs.setReferenceFilter("selected");
    bool selectedBodyOnly = dialogs.referenceDialog().value("selectedOnly").toBool();
    for (int row = 0; row < dialogs.referenceChoices()->rowCount(); ++row) {
        const QVariantMap ref = dialogs.referenceChoices()->index(row, 0)
            .data(MapListModel::RecordRole).toMap();
        selectedBodyOnly &= ref.value("selected").toBool()
            && ref.value("kind").toString() == "body";
    }
    check(selectedBodyOnly, "selected filter combines with body type and volume scope");
    dialogs.setReferenceFilter("selected");
    dialogs.selectAllVisibleReferences();
    check(dialogs.referenceDialog().value("selectedCount").toInt() >= selectedBeforeFilter,
          "select all adds only visible matches without removing hidden selections");
    dialogs.clearReferenceChoices();
    check(dialogs.referenceDialog().value("selectedCount").toInt() == 0
              && dialogs.referenceDialog().value("wordCount").toInt() > 0,
          "clear removes optional references but keeps fixed context");
    dialogs.discardReferenceDialog();
    check(dialogs.aiReferenceSummary().contains(QStringLiteral("已选 %1").arg(initialRefs)),
          "cancel preserves confirmed reference selection");
    dialogs.requestReferenceDialog();
    dialogs.clearReferenceChoices();
    check(dialogs.confirmReferenceDialog()
              && dialogs.aiReferenceSummary().contains(QStringLiteral("已选 0")),
          "confirm persists empty optional selection");
    dialogs.requestReferenceDialog();
    dialogs.toggleReferenceChoice("chapter-body:ch1", true);
    dialogs.setSelectedChapterId("ch3");
    check(!dialogs.confirmReferenceDialog(), "changed AI object rejects stale dialog commit");
    dialogs.requestReferenceDialog();
    check(dialogs.referenceDialog().value("objectLabel").toString().contains(
              dialogs.chapterTitle()), "new chapter opens its own reference session");
    dialogs.discardReferenceDialog();
    dialogs.setSelectedChapterId("ch2");
    check(dialogs.aiReferenceSummary().contains(QStringLiteral("已选 0")),
          "object switch does not overwrite prior chapter references");

    AppController candidateEdits;
    candidateEdits.setModule(QStringLiteral("chapter"));
    candidateEdits.setSelectedChapterId(QStringLiteral("ch1"));
    const QString bodyBeforeCandidate = candidateEdits.chapterBody();
    candidateEdits.generateCandidate(QStringLiteral("验证编辑后的候选"));
    candidateEdits.applyCandidate(QStringLiteral("作者修改后的候选"));
    check(candidateEdits.chapterBody()
              == bodyBeforeCandidate + QStringLiteral("\n\n作者修改后的候选")
              && candidateEdits.candidate().isEmpty(),
          "AI candidate applies edited text and clears its draft");

    AppController story;
    check(story.storyEvents().isEmpty(), "chapters without confirmed changes create no nodes");
    const QString sceneId = story.addScene("ch1");
    const QString beatId = story.addBeat("ch1", sceneId);
    const QString relationId = story.createRelationType({{"from", "ling"}, {"fromType", "character"},
                                                         {"to", "s1"}, {"toType", "lore"},
                                                         {"label", QStringLiteral("守护")}, {"initialActive", false}});
    const QString parallelId = story.createRelationType({{"from", "ling"}, {"fromType", "character"},
                                                         {"to", "s1"}, {"toType", "lore"},
                                                         {"label", QStringLiteral("知晓")}, {"initialActive", true}});
    check(!relationId.isEmpty() && !parallelId.isEmpty() && relationId != parallelId,
          "mixed endpoints allow parallel relationship types");
    const QString itemId = story.addImportantItem("ling", QStringLiteral("铭牌"), {}, false);
    const QString capabilityId = story.addCapability("ling", QStringLiteral("频率辨识"), {}, false);
    const QVariantMap draft = {{"title", QStringLiteral("进入观测站")}, {"sceneId", sceneId},
                               {"beatId", beatId}, {"effects", QVariantList{
        QVariantMap{{"type", "character"}, {"charId", "ling"}, {"field", "displayName"}, {"value", QStringLiteral("霜")}},
        QVariantMap{{"type", "lore"}, {"loreId", "s1"}, {"field", "state"}, {"value", QStringLiteral("重新启用")}},
        QVariantMap{{"type", "relation"}, {"relationId", relationId}, {"operation", "start"}, {"state", QStringLiteral("守护中")}},
        QVariantMap{{"type", "knowledge"}, {"subjectId", "ling"}, {"observerId", "reader"}, {"value", "suspect"}},
        QVariantMap{{"type", "item"}, {"itemId", itemId}, {"operation", "gain"}, {"toCharId", "ling"}},
        QVariantMap{{"type", "capability"}, {"charId", "ling"}, {"capabilityId", capabilityId}, {"operation", "unlock"}}
    }}};
    const QString proposalId = story.saveChangeProposal("ch1", draft);
    check(!proposalId.isEmpty() && story.storyEvents().isEmpty()
              && story.characterState("ling", {{"chapterId", "__latest__"}}).value("displayName").toString() == QStringLiteral("凌霜"),
          "pending proposal does not change any snapshot");
    check(story.characterProgression("ling").value("events").toList().isEmpty(),
          "character progression cache starts without confirmed events");
    const QVariantMap preview = story.previewChange("ch1", draft);
    check(preview.value("valid").toBool() && preview.value("changes").toList().size() == 6,
          "composite preview validates and shows each before-after change");
    check(story.confirmProposal("ch1", proposalId), "candidate confirmation commits event");
    check(story.characterProgression("ling").value("events").toList().size() == 1,
          "character progression cache refreshes after a confirmed event");
    const QVariantMap event = story.storyEvents().first().toMap();
    const QVariantList ledgerChanges = story.eventChanges("ch1", event.value("id").toString());
    check(ledgerChanges.size() == 6
              && ledgerChanges.first().toMap().value("before").toString() == QStringLiteral("凌霜")
              && ledgerChanges.first().toMap().value("after").toString() == QStringLiteral("霜"),
          "confirmed ledger replays actual before-after differences");
    const QVariantMap before = {{"chapterId", "ch1"}, {"sceneId", sceneId}, {"beatId", beatId},
                                {"order", event.value("order")}, {"side", "before"}};
    const QVariantMap after = {{"chapterId", "ch1"}, {"sceneId", sceneId}, {"beatId", beatId},
                               {"order", event.value("order")}, {"side", "after"}};
    check(story.characterState("ling", before).value("displayName").toString() == QStringLiteral("凌霜")
              && story.characterState("ling", after).value("displayName").toString() == QStringLiteral("霜")
              && story.characterState("ling", after).value("sources").toMap().value("displayName").toMap().value("id") == event.value("id"),
          "event before-after and field provenance resolve correctly");
    check(!story.relationState(relationId, before).value("active").toBool()
              && story.relationState(relationId, after).value("active").toBool()
              && story.relationState(parallelId, after).value("active").toBool()
              && story.loreState("s1", after).value("state").toString() == QStringLiteral("重新启用")
              && story.itemState(itemId, after).value("ownerId").toString() == "ling"
              && story.characterState("ling", after).value("abilityStates").toMap().value(capabilityId).toBool(),
          "all projections use the same confirmed event");
    story.setModule(QStringLiteral("chapter"));
    story.setSelectedChapterId("ch1");
    bool sceneOption = false, beatOption = false, endOption = false;
    for (const QVariant &value : story.writingPositionOptions()) {
        const QString id = value.toMap().value("id").toString();
        sceneOption |= id == sceneId;
        beatOption |= id == "beat:" + beatId;
        endOption |= id == "__end__";
    }
    check(sceneOption && beatOption && endOption && story.writingPosition().isEmpty(),
          "writing position offers chapter opening, scene, beat, and chapter end");
    story.requestReferenceDialog();
    story.previewReferenceChoice("char:ling");
    const QString openingReference = story.referenceDialog().value("previewText").toString();
    bool futureReferenceVisible = false;
    for (int row = 0; row < story.referenceChoices()->rowCount(); ++row)
        futureReferenceVisible |= story.referenceChoices()->index(row, 0)
            .data(MapListModel::RecordRole).toMap().value("id").toString() == "chapter-outline:ch2";
    check(openingReference.startsWith(QStringLiteral("凌霜 ·")) && !futureReferenceVisible,
          "chapter opening reference uses baseline and excludes future chapter outline");
    story.discardReferenceDialog();
    story.setWritingPosition(sceneId);
    story.requestReferenceDialog();
    story.previewReferenceChoice("char:ling");
    check(story.referenceDialog().value("previewText").toString().startsWith(QStringLiteral("凌霜 ·")),
          "scene-before writing position excludes events in that scene");
    story.discardReferenceDialog();
    story.setWritingPosition("beat:" + beatId);
    story.requestReferenceDialog();
    story.previewReferenceChoice("char:ling");
    check(story.referenceDialog().value("previewText").toString().startsWith(QStringLiteral("霜 ·"))
              && story.aiObjectLabel().contains(QStringLiteral("后")),
          "beat-after writing position includes confirmed event state");
    story.discardReferenceDialog();
    story.setWritingPosition("__end__");
    check(story.aiObjectLabel().contains(QStringLiteral("章末")),
          "chapter-end writing position has a distinct AI context");
    QVariantMap duplicate = draft;
    duplicate.insert("effects", QVariantList{
        QVariantMap{{"type", "character"}, {"charId", "ling"}, {"field", "state"}, {"value", QStringLiteral("警觉")}},
        QVariantMap{{"type", "character"}, {"charId", "ling"}, {"field", "state"}, {"value", QStringLiteral("戒备")}}
    });
    check(story.previewChange("ch1", duplicate).value("error").toString().contains(QStringLiteral("重复")),
          "duplicate target field cannot be confirmed");
    story.confirmAction("remove-character", "ling");
    check(!story.characterById("ling").isEmpty(), "referenced character cannot be removed");
    check(story.revokeEvent("ch1", event.value("id").toString())
              && story.storyEvents().isEmpty()
              && !story.relationState(relationId, {{"chapterId", "__latest__"}}).value("active").toBool(),
          "revoking confirmation recomputes all projections");

    AppController relationStory;
    const QVariantMap relationDefinition = {{"from", "ling"}, {"fromType", "character"},
                                            {"to", "s1"}, {"toType", "lore"},
                                            {"label", QStringLiteral("守护")}, {"initialActive", false}};
    const QString changingRelation = relationStory.createRelationType(relationDefinition);
    QVariantMap parallelDefinition = relationDefinition;
    parallelDefinition.insert("label", QStringLiteral("知情"));
    parallelDefinition.insert("initialActive", true);
    const QString unchangedRelation = relationStory.createRelationType(parallelDefinition);
    const QVariantMap startDraft = {{"title", QStringLiteral("开始守护")}, {"effects", QVariantList{
        QVariantMap{{"type", "relation"}, {"relationId", changingRelation},
                    {"operation", "start"}, {"state", QStringLiteral("守护中")},
                    {"note", QStringLiteral("共同守护观测站")}}
    }}};
    check(relationStory.previewChange("ch1", startDraft).value("changes").toList().size() == 2
              && relationStory.confirmChange("ch1", startDraft)
              && relationStory.relationState(changingRelation, {{"chapterId", "ch1"}}).value("note")
                     == QStringLiteral("共同守护观测站"),
          "relationship event keeps its note and previews the note difference");
    const QVariantMap endDraft = {{"title", QStringLiteral("结束守护")}, {"effects", QVariantList{
        QVariantMap{{"type", "relation"}, {"relationId", changingRelation},
                    {"operation", "end"}, {"note", QStringLiteral("任务已经完成")}}
    }}};
    check(relationStory.confirmChange("ch2", endDraft)
              && !relationStory.relationState(changingRelation, {{"chapterId", "__latest__"}}).value("active").toBool()
              && relationStory.relationState(unchangedRelation, {{"chapterId", "__latest__"}}).value("active").toBool()
              && relationStory.storyEvents("relation", changingRelation).size() == 2,
          "ended relationship keeps history without affecting a parallel relationship");
    const QVariantList relationHistory = relationStory.storyEvents("relation", changingRelation);
    const QString endEventId = relationHistory.isEmpty() ? QString()
        : relationHistory.last().toMap().value("id").toString();
    check(!endEventId.isEmpty() && relationStory.revokeEvent("ch2", endEventId)
              && relationStory.relationState(changingRelation, {{"chapterId", "__latest__"}}).value("active").toBool()
              && relationStory.relationState(changingRelation, {{"chapterId", "__latest__"}}).value("note")
                     == QStringLiteral("共同守护观测站"),
          "revoking relationship end restores the previous state and note");

    qInfo() << "Model smoke result" << (passed ? "PASS" : "FAIL");
    return passed;
}

void runUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                AppController &controller, const QString &outputDirectory,
                int &exitCode)
{
    auto state = std::make_shared<SmokeState>();
    state->directory = outputDirectory;
    state->exitCode = &exitCode;
    if (qEnvironmentVariableIntValue("MOYU_UI_SMOKE_STATUS_ONLY") != 0)
        state->stage = 59;
    if (!QDir().mkpath(outputDirectory)) {
        exitCode = 1;
        qWarning() << "Cannot create UI smoke output directory" << outputDirectory;
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window) {
        exitCode = 1;
        qWarning() << "UI smoke did not find the application window";
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }

    const QString sizeSpec = qEnvironmentVariable("MOYU_UI_SMOKE_SIZE");
    const QStringList dimensions = sizeSpec.split('x');
    if (dimensions.size() == 2) {
        bool widthOk = false;
        bool heightOk = false;
        const int width = dimensions.at(0).toInt(&widthOk);
        const int height = dimensions.at(1).toInt(&heightOk);
        if (widthOk && heightOk && width >= window->minimumWidth()
            && height >= window->minimumHeight()) {
            window->resize(width, height);
        }
    }
    if (qEnvironmentVariableIntValue("MOYU_UI_SMOKE_AI_VISIBLE") != 0)
        controller.setAiVisible(true);

    auto capture = [window, state](const QString &name) {
        const QImage image = window->grabWindow();
        const QString path = QDir(state->directory).filePath(name + ".png");
        if (image.isNull() || !image.save(path)) {
            state->passed = false;
            qWarning() << "UI smoke capture failed" << path;
        } else {
            qInfo() << "UI smoke captured" << path << image.size();
        }
    };

    auto clickItem = [window, state](const QString &name) {
        auto *item = findVisualItem(window->contentItem(), name);
        if (!item || !item->isVisible() || item->width() <= 0 || item->height() <= 0) {
            state->passed = false;
            qWarning() << "UI smoke cannot click" << name;
            return;
        }
        const QPoint point = item->mapToScene(QPointF(item->width() / 2,
                                                     item->height() / 2)).toPoint();
        qInfo() << "UI smoke click" << name << point << item->size();
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, point);
    };

    auto awaitItem = [window, state](const QString &name) {
        QQuickItem *item = findVisualItem(window->contentItem(), name);
        if (item && item->isVisible() && item->isEnabled()
            && item->width() > 0 && item->height() > 0) {
            const QRectF rect = item->mapRectToScene(
                QRectF(0, 0, item->width(), item->height()));
            state->stableTicks = state->waitingName == name && state->waitingRect == rect
                ? state->stableTicks + 1 : 1;
            state->waitingName = name;
            state->waitingRect = rect;
            if (state->stableTicks >= 2) {
                state->waitTicks = 0;
                state->stableTicks = 0;
                state->waitingName.clear();
                return true;
            }
        }
        if (++state->waitTicks <= 20) {
            --state->stage;
            return false;
        }
        state->passed = false;
        state->waitTicks = 0;
        qWarning() << "UI smoke timed out waiting for" << name;
        return true;
    };

    auto dragItem = [window, state](const QString &sourceName,
                                    const QString &targetName) {
        QQuickItem *source = findVisualItem(window->contentItem(), sourceName);
        QQuickItem *target = findVisualItem(window->contentItem(), targetName);
        if (!source || !target || !source->isVisible() || !target->isVisible()) {
            state->passed = false;
            qWarning() << "UI smoke cannot drag" << sourceName << targetName;
            return;
        }
        const QPoint from = source->mapToScene(
            QPointF(source->width() / 2, source->height() / 2)).toPoint();
        const QPoint to = target->mapToScene(QPointF(target->width() / 2, 8)).toPoint();
        qInfo() << "UI smoke drag" << sourceName << from << targetName << to;
        QTest::mousePress(window, Qt::LeftButton, Qt::NoModifier, from);
        for (int step = 1; step <= 12; ++step) {
            const QPoint position = from + (to - from) * step / 12;
            QTest::mouseMove(window, position, 12);
        }
        QTest::mouseRelease(window, Qt::LeftButton, Qt::NoModifier, to);
    };

    auto *timer = new QTimer(&app);
    timer->setInterval(350);
    QObject::connect(timer, &QTimer::timeout, &app,
                     [timer, state, window, &app, &controller, capture, clickItem, awaitItem, dragItem] {
        switch (state->stage++) {
        case 0:
            controller.setModule(QStringLiteral("setting"));
            break;
        case 1: {
            if (!awaitItem(QStringLiteral("settingsPage"))) return;
            QQuickItem *fpsBadge = findVisualItem(window->contentItem(),
                                                  QStringLiteral("fpsIndicator"));
            QQuickItem *fpsLabel = findVisualItem(window->contentItem(),
                                                  QStringLiteral("fpsLabel"));
            const QString fpsText = fpsLabel ? fpsLabel->property("text").toString() : QString();
            bool numericFps = false;
            fpsText.mid(4).toInt(&numericFps);
            if (!fpsBadge || !fpsLabel || !fpsText.startsWith(QStringLiteral("FPS "))
                || !numericFps) {
                state->passed = false;
                qWarning() << "UI smoke FPS indicator is missing or invalid" << fpsText;
            }
            QObject *settings = window->findChild<QObject *>("settingsPage");
            if (!settings || !settings->setProperty("currentTab", AppController::SettingCharacters)) {
                state->passed = false;
                qWarning() << "UI smoke could not open character tab";
            }
            break;
        }
        case 2: {
            capture(QStringLiteral("characters"));
            clickItem(QStringLiteral("relationshipGraphTab"));
            QObject *settings = window->findChild<QObject *>("settingsPage");
            if (!settings || settings->property("currentTab").toInt() != AppController::SettingRelationships) {
                state->passed = false;
                qWarning() << "UI smoke could not open relationship graph";
            }
            break;
        }
        case 3:
            capture(QStringLiteral("relationship-graph"));
            if (QObject *settings = window->findChild<QObject *>("settingsPage")) {
                if (settings->property("currentTab").toInt() != AppController::SettingRelationships) {
                    state->passed = false;
                    qWarning() << "UI smoke relationship graph did not remain open";
                }
            }
            controller.setModule(QStringLiteral("outline"));
            if (!findVisualItem(window->contentItem(), QStringLiteral("settingsPage"))
                && !findVisualItem(window->contentItem(), QStringLiteral("outlinePage"))) {
                state->passed = false;
                qWarning() << "UI smoke page switch exposed an empty content area";
            }
            capture(QStringLiteral("switch-pending"));
            break;
        case 4:
            if (!awaitItem(QStringLiteral("outline-drag-handle-ch2"))) return;
            capture(QStringLiteral("outline-open"));
            if (!findVisualItem(window->contentItem(), QStringLiteral("outlineCastPicker"))) {
                state->passed = false;
                qWarning() << "UI smoke outline cast entry is missing";
            }
            dragItem(QStringLiteral("outline-drag-handle-ch2"),
                     QStringLiteral("outline-chapter-ch1"));
            break;
        case 5:
            if (controller.chapterAt(0).value("id").toString() != "ch2"
                || !controller.canUndoChapterMove()) {
                state->passed = false;
                qWarning() << "UI smoke chapter drag did not reorder";
            }
            capture(QStringLiteral("outline-moved"));
            dragItem(QStringLiteral("outline-drag-handle-ch2"),
                     QStringLiteral("undoChapterMove"));
            if (controller.chapterAt(0).value("id").toString() != "ch2") {
                state->passed = false;
                qWarning() << "UI smoke drag outside the list changed chapter order";
            }
            clickItem(QStringLiteral("undoChapterMove"));
            break;
        case 6:
            if (controller.chapterAt(0).value("id").toString() != "ch1"
                || controller.canUndoChapterMove()) {
                state->passed = false;
                qWarning() << "UI smoke undo did not restore order";
            }
            dragItem(QStringLiteral("outline-drag-handle-ch2"),
                     QStringLiteral("outline-volume-toggle-v2"));
            break;
        case 7:
            if (controller.chapterById("ch2").value("volumeId").toString() != "v2"
                || controller.volumeChapterCount("v2") != 5) {
                state->passed = false;
                qWarning() << "UI smoke cross-volume drag did not move chapter";
            }
            capture(QStringLiteral("outline-cross-volume"));
            clickItem(QStringLiteral("undoChapterMove"));
            break;
        case 8:
            if (controller.chapterById("ch2").value("volumeId").toString() != "v1") {
                state->passed = false;
                qWarning() << "UI smoke cross-volume undo did not restore volume";
            }
            if (QObject *picker = window->findChild<QObject *>(
                    QStringLiteral("chapterVolumePicker"))) {
                if (!QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 1))) {
                    state->passed = false;
                    qWarning() << "UI smoke could not activate chapter volume selector";
                }
            } else {
                state->passed = false;
                qWarning() << "UI smoke could not find chapter volume selector";
            }
            break;
        case 9:
            if (controller.chapterById("ch1").value("volumeId").toString() != "v2") {
                state->passed = false;
                qWarning() << "UI smoke volume selector did not move chapter";
            }
            clickItem(QStringLiteral("undoChapterMove"));
            break;
        case 10:
            if (controller.chapterById("ch1").value("volumeId").toString() != "v1") {
                state->passed = false;
                qWarning() << "UI smoke volume selector undo did not restore chapter";
            }
            state->outlineRowsBeforeCollapse = controller.outlineRows()->rowCount();
            clickItem(QStringLiteral("outline-volume-toggle-v1"));
            break;
        case 11:
            if (controller.outlineRows()->rowCount() >= state->outlineRowsBeforeCollapse) {
                state->passed = false;
                qWarning() << "UI smoke volume did not collapse";
            }
            capture(QStringLiteral("outline-collapsed"));
            clickItem(QStringLiteral("outline-volume-toggle-v1"));
            controller.setModule(QStringLiteral("chapter"));
            break;
        case 12:
            if (!awaitItem(QStringLiteral("outlineDrawerToggle"))) return;
            if (controller.outlineRows()->rowCount() != state->outlineRowsBeforeCollapse) {
                state->passed = false;
                qWarning() << "UI smoke volume did not expand";
            }
            capture(QStringLiteral("chapter-closed"));
            clickItem(QStringLiteral("outlineDrawerToggle"));
            if (controller.outlineDrawerState() != AppController::DrawerOpen) {
                state->passed = false;
                qWarning() << "UI smoke chapter outline did not open";
            }
            break;
        case 13:
            capture(QStringLiteral("chapter-open"));
            if (!findVisualItem(window->contentItem(), QStringLiteral("chapterCastPicker"))) {
                state->passed = false;
                qWarning() << "UI smoke chapter cast entry is missing";
            }
            clickItem(QStringLiteral("outlineDrawerClose"));
            if (controller.outlineDrawerState() != AppController::DrawerClosed) {
                state->passed = false;
                qWarning() << "UI smoke chapter outline did not close";
            }
            controller.setModule(QStringLiteral("review"));
            break;
        case 14:
            if (!awaitItem(QStringLiteral("compareLatestVersions"))) return;
            capture(QStringLiteral("review"));
            clickItem(QStringLiteral("compareLatestVersions"));
            break;
        case 15:
            if (!controller.comparisonReady()
                || controller.versionDiffRows()->rowCount() == 0
                || !findVisualItem(window->contentItem(), QStringLiteral("versionDiffList"))) {
                state->passed = false;
                qWarning() << "UI smoke latest version comparison did not render";
            }
            capture(QStringLiteral("review-compared"));
            clickItem(QStringLiteral("importantVersionsFilter"));
            break;
        case 16:
            if (!controller.importantVersionsOnly()
                || controller.visibleVersions()->rowCount() != 1
                || controller.comparisonLeftId().isEmpty()
                || controller.comparisonRightId().isEmpty()) {
                state->passed = false;
                qWarning() << "UI smoke important filter lost comparison selection";
            }
            capture(QStringLiteral("review-important"));
            clickItem(QStringLiteral("allVersionsFilter"));
            break;
        case 17:
            if (controller.importantVersionsOnly()
                || controller.visibleVersions()->rowCount() != 2) {
                state->passed = false;
                qWarning() << "UI smoke all version filter failed";
            }
            clickItem(QStringLiteral("selectLeftVersion-v2"));
            break;
        case 18:
            if (controller.comparisonLeftId() != QStringLiteral("v2")) {
                state->passed = false;
                qWarning() << "UI smoke left version button failed";
            }
            if (QObject *picker = window->findChild<QObject *>(
                    QStringLiteral("leftVersionPicker"))) {
                if (!QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 1))) {
                    state->passed = false;
                    qWarning() << "UI smoke left version picker did not activate";
                }
            } else {
                state->passed = false;
                qWarning() << "UI smoke left version picker was missing";
            }
            break;
        case 19:
            if (controller.comparisonLeftId() != QStringLiteral("v1")) {
                state->passed = false;
                qWarning() << "UI smoke left version picker selected wrong version";
            }
            clickItem(QStringLiteral("selectLeftVersion-v2"));
            clickItem(QStringLiteral("selectRightVersion-v1"));
            break;
        case 20:
            if (controller.comparisonLeftId() != QStringLiteral("v2")
                || controller.comparisonRightId() != QStringLiteral("v1")) {
                state->passed = false;
                qWarning() << "UI smoke version-side buttons selected wrong versions";
            }
            clickItem(QStringLiteral("runVersionCompare"));
            break;
        case 21:
            if (!controller.comparisonReady()) {
                state->passed = false;
                qWarning() << "UI smoke selected version comparison did not finish";
            }
            capture(QStringLiteral("review-swapped"));
            clickItem(QStringLiteral("restoreVersion-v1"));
            break;
        case 22:
            if (QObject *confirm = window->findChild<QObject *>(
                    QStringLiteral("confirmDialog"))) {
                if (!confirm->property("visible").toBool()) {
                    state->passed = false;
                    qWarning() << "UI smoke restore confirmation did not open";
                }
            } else {
                state->passed = false;
                qWarning() << "UI smoke confirmation dialog was missing";
            }
            QTest::keyClick(window, Qt::Key_Escape);
            break;
        case 23:
            if (QObject *confirm = window->findChild<QObject *>(
                    QStringLiteral("confirmDialog"))) {
                if (confirm->property("visible").toBool()) {
                    state->passed = false;
                    qWarning() << "UI smoke restore dialog did not close on Escape";
                }
            }
            if (controller.selectedVersionCount() != 2
                || controller.chapterBody() != controller.versionById(
                    QStringLiteral("v1")).value("body").toString()) {
                // The seed's live chapter body matches v1; cancellation must not add versions.
                state->passed = false;
                qWarning() << "UI smoke canceled restore changed chapter content";
            }
            clickItem(QStringLiteral("restoreVersion-v1"));
            break;
        case 24:
            clickItem(QStringLiteral("confirmDialogAccept"));
            break;
        case 25:
            if (controller.selectedVersionCount() != 4
                || controller.versionAt(0).value("title").toString()
                       != QStringLiteral("恢复：初稿 · 自动记录")
                || controller.versionAt(1).value("title").toString()
                       != QStringLiteral("恢复前版本")
                || controller.versionById(QStringLiteral("v2")).isEmpty()) {
                state->passed = false;
                qWarning() << "UI smoke confirmed restore lost its history";
            }
            capture(QStringLiteral("review-restored"));
            controller.setModule(QStringLiteral("outline"));
            if (!awaitItem(QStringLiteral("outlineCastPicker"))) return;
            clickItem(QStringLiteral("outlineCastPicker"));
            break;
        case 26:
            if (!controller.castDialog().value("active").toBool()
                || !window->findChild<QObject *>(QStringLiteral("castDialog"))) {
                state->passed = false;
                qWarning() << "UI smoke outline cast entry did not open dialog";
            }
            if (QQuickItem *close = findVisualItem(window->contentItem(),
                                                   QStringLiteral("castDialogClose"))) {
                const QObject *popup = window->findChild<QObject *>(QStringLiteral("castDialog"));
                const qreal right = popup ? popup->property("x").toDouble()
                    + popup->property("width").toDouble() : window->width();
                if (close->mapToScene(QPointF(0, 0)).x() < right - 90) {
                    state->passed = false;
                    qWarning() << "UI smoke cast close button is not right-aligned";
                }
            } else {
                state->passed = false;
                qWarning() << "UI smoke cast close button is missing";
            }
            capture(QStringLiteral("cast-dialog"));
            clickItem(QStringLiteral("newNpcButton"));
            break;
        case 27:
            capture(QStringLiteral("cast-new-npc"));
            clickItem(QStringLiteral("npcName"));
            QTest::keyClick(window, 'G');
            QTest::keyClick(window, 'u');
            QTest::keyClick(window, 'i');
            QTest::keyClick(window, 'd');
            QTest::keyClick(window, 'e');
            clickItem(QStringLiteral("addNpcDraft"));
            break;
        case 28:
            if (controller.castDialog().value("selectedCount").toInt() != 3) {
                state->passed = false;
                qWarning() << "UI smoke draft NPC was not selected";
            }
            capture(QStringLiteral("cast-selected-npc"));
            QTest::keyClick(window, Qt::Key_Escape);
            break;
        case 29:
            if (controller.castDialog().value("active").toBool()
                || controller.chapterById("ch1").value("castIds").toList().size() != 2) {
                state->passed = false;
                qWarning() << "UI smoke Escape did not discard cast draft";
            }
            controller.setModule(QStringLiteral("chapter"));
            if (!awaitItem(QStringLiteral("outlineDrawerToggle"))) return;
            clickItem(QStringLiteral("outlineDrawerToggle"));
            break;
        case 30:
            if (controller.outlineDrawerState() != AppController::DrawerOpen) {
                state->passed = false;
                qWarning() << "UI smoke chapter outline drawer did not open";
            }
            clickItem(QStringLiteral("chapterCastPicker"));
            break;
        case 31:
            if (!controller.castDialog().value("active").toBool()) {
                state->passed = false;
                qWarning() << "UI smoke chapter cast entry did not open dialog";
            }
            clickItem(QStringLiteral("castChoice-xavier"));
            break;
        case 32:
            if (controller.castDialog().value("selectedCount").toInt() != 3) {
                state->passed = false;
                qWarning() << "UI smoke cast checkbox did not change draft";
            }
            QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, QPoint(12, 120));
            break;
        case 33:
            if (controller.castDialog().value("active").toBool()
                || controller.chapterById("ch1").value("castIds").toList().size() != 2) {
                state->passed = false;
                qWarning() << "UI smoke outside click did not discard cast draft";
            }
            controller.setModule(QStringLiteral("outline"));
            controller.setAiVisible(true);
            state->referenceSummaryBeforeDialog = controller.aiReferenceSummary();
            if (!awaitItem(QStringLiteral("aiReferencePicker"))) return;
            clickItem(QStringLiteral("aiReferencePicker"));
            break;
        case 34:
            if (!controller.referenceDialog().value("active").toBool()
                || !window->findChild<QObject *>(QStringLiteral("referenceDialog"))) {
                state->passed = false;
                qWarning() << "UI smoke AI reference entry did not open dialog";
            }
            if (QQuickItem *close = findVisualItem(window->contentItem(),
                                                   QStringLiteral("referenceDialogClose"))) {
                const QObject *popup = window->findChild<QObject *>(QStringLiteral("referenceDialog"));
                const qreal right = popup ? popup->property("x").toDouble()
                    + popup->property("width").toDouble() : window->width();
                if (close->mapToScene(QPointF(0, 0)).x() < right - 90) {
                    state->passed = false;
                    qWarning() << "UI smoke reference close button is not right-aligned";
                }
            } else {
                state->passed = false;
                qWarning() << "UI smoke reference close button is missing";
            }
            capture(QStringLiteral("reference-dialog"));
            controller.previewReferenceChoice(QStringLiteral("chapter-body:ch1"));
            controller.setReferenceBodyMode(QStringLiteral("tail"));
            break;
        case 35:
            capture(QStringLiteral("reference-body-tail"));
            clickItem(QStringLiteral("clearReferences"));
            break;
        case 36:
            if (controller.referenceDialog().value("selectedCount").toInt() != 0) {
                state->passed = false;
                qWarning() << "UI smoke clear references failed";
            }
            capture(QStringLiteral("reference-cleared"));
            QTest::keyClick(window, Qt::Key_Escape);
            break;
        case 37:
            if (controller.referenceDialog().value("active").toBool()
                || controller.aiReferenceSummary() != state->referenceSummaryBeforeDialog) {
                state->passed = false;
                qWarning() << "UI smoke Escape did not discard reference draft";
            }
            clickItem(QStringLiteral("aiReferencePicker"));
            break;
        case 38:
            if (!controller.referenceDialog().value("active").toBool()) {
                state->passed = false;
                qWarning() << "UI smoke reference dialog did not reopen";
            }
            clickItem(QStringLiteral("clearReferences"));
            QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, QPoint(12, 120));
            break;
        case 39:
            if (controller.referenceDialog().value("active").toBool()
                || controller.aiReferenceSummary() != state->referenceSummaryBeforeDialog) {
                state->passed = false;
                qWarning() << "UI smoke outside click did not discard reference draft";
            }
            clickItem(QStringLiteral("aiReferencePicker"));
            break;
        case 40:
            clickItem(QStringLiteral("referenceDialogClose"));
            break;
        case 41:
            if (controller.referenceDialog().value("active").toBool()) {
                state->passed = false;
                qWarning() << "UI smoke close button did not close reference dialog";
            }
            clickItem(QStringLiteral("aiReferencePicker"));
            break;
        case 42:
            clickItem(QStringLiteral("clearReferences"));
            clickItem(QStringLiteral("confirmReferences"));
            break;
        case 43:
            if (controller.referenceDialog().value("active").toBool()
                || !controller.aiReferenceSummary().contains(QStringLiteral("已选 0"))) {
                state->passed = false;
                qWarning() << "UI smoke reference confirmation did not update AI summary";
            }
            clickItem(QStringLiteral("outlineCastPicker"));
            break;
        case 44:
            clickItem(QStringLiteral("castChoice-xavier"));
            clickItem(QStringLiteral("confirmCast"));
            break;
        case 45:
            if (controller.castDialog().value("active").toBool()
                || !controller.chapterById("ch1").value("castIds").toList()
                        .contains(QStringLiteral("xavier"))
                || !controller.chapterById("ch1").value("cast").toString()
                        .contains(QStringLiteral("泽维尔"))) {
                state->passed = false;
                qWarning() << "UI smoke cast confirmation did not update chapter summary";
            }
            clickItem(QStringLiteral("toggleRail"));
            break;
        case 46: {
            QQuickItem *sidebar = findVisualItem(window->contentItem(),
                                                 QStringLiteral("leftSideBar"));
            if (!sidebar || sidebar->width() > 66 || controller.railVisible()) {
                state->passed = false;
                qWarning() << "UI smoke sidebar did not collapse";
            }
            capture(QStringLiteral("sidebar-compact"));
            clickItem(QStringLiteral("sidebar-nav-setting"));
            break;
        }
        case 47: {
            QQuickItem *indicator = findVisualItem(window->contentItem(),
                                                   QStringLiteral("sidebarSelectionIndicator"));
            if (controller.module() != QStringLiteral("setting") || !indicator) {
                state->passed = false;
                qWarning() << "UI smoke sidebar selection lost its target";
            } else if (std::abs(indicator->y() - 58) > 2) {
                if (++state->waitTicks <= 10) {
                    --state->stage;
                    return;
                }
                state->passed = false;
                qWarning() << "UI smoke sidebar selection did not settle"
                           << indicator->y();
            }
            state->waitTicks = 0;
            capture(QStringLiteral("sidebar-selected"));
            clickItem(QStringLiteral("toggleRail"));
            break;
        }
        case 48: {
            QQuickItem *sidebar = findVisualItem(window->contentItem(),
                                                 QStringLiteral("leftSideBar"));
            if (!sidebar || !controller.railVisible()) {
                state->passed = false;
                qWarning() << "UI smoke sidebar did not expand";
            }
            if (sidebar && sidebar->width() < 188) {
                --state->stage;
                return;
            }
            capture(QStringLiteral("sidebar-expanded"));
            controller.setModule(QStringLiteral("outline"));
            controller.setModule(QStringLiteral("chapter"));
            if (!findVisualItem(window->contentItem(), QStringLiteral("settingsPage"))
                && !findVisualItem(window->contentItem(), QStringLiteral("chapterPage"))) {
                state->passed = false;
                qWarning() << "UI smoke rapid switch exposed an empty content area";
            }
            break;
        }
        case 49:
            if (!awaitItem(QStringLiteral("chapterPage"))) return;
            if (controller.module() != QStringLiteral("chapter")) {
                state->passed = false;
                qWarning() << "UI smoke rapid switch landed on the wrong page";
            }
            clickItem(QStringLiteral("titleCommandField"));
            break;
        case 50: {
            QObject *popup = window->findChild<QObject *>(QStringLiteral("titleCommandPopup"));
            if (!popup || !popup->property("visible").toBool()) {
                state->passed = false;
                qWarning() << "UI smoke command center did not open";
            }
            capture(QStringLiteral("title-command-center"));
            for (const char *key = "setting"; *key; ++key)
                QTest::keyClick(window, *key);
            break;
        }
        case 51: {
            const QVariantList results = WorkspaceCommandsQml::instance->results();
            if (results.size() != 1
                || results.first().toMap().value(QStringLiteral("id"))
                       != QStringLiteral("nav.setting")) {
                state->passed = false;
                qWarning() << "UI smoke command search did not filter" << results;
            }
            QTest::keyClick(window, Qt::Key_Return);
            break;
        }
        case 52:
            if (controller.module() != QStringLiteral("setting")) {
                state->passed = false;
                qWarning() << "UI smoke command did not navigate";
            }
            clickItem(QStringLiteral("titleBackButton"));
            break;
        case 53:
            if (controller.module() != QStringLiteral("chapter")) {
                state->passed = false;
                qWarning() << "UI smoke back button did not restore the prior module";
            }
            clickItem(QStringLiteral("titleViewMenu"));
            break;
        case 54: {
            QObject *popup = window->findChild<QObject *>(QStringLiteral("titleViewPopup"));
            if (!popup || !popup->property("visible").toBool()) {
                state->passed = false;
                qWarning() << "UI smoke view menu did not open";
            }
            capture(QStringLiteral("title-view-menu"));
            clickItem(QStringLiteral("openAppearanceSettings"));
            break;
        }
        case 55: {
            QObject *dialog = window->findChild<QObject *>(QStringLiteral("appearanceDialog"));
            QObject *radiusInput = window->findChild<QObject *>(QStringLiteral("appearanceCornerRadius"));
            QObject *themePicker = window->findChild<QObject *>(QStringLiteral("appearanceThemePicker"));
            QQuickItem *railButton = findVisualItem(window->contentItem(),
                                                   QStringLiteral("toggleRail"));
            QObject *buttonBackground = railButton
                ? railButton->property("background").value<QQuickItem *>() : nullptr;
            if (!dialog || !dialog->property("visible").toBool()
                || !radiusInput || !themePicker || !buttonBackground) {
                state->passed = false;
                qWarning() << "UI smoke appearance dialog did not open correctly";
                QTest::keyClick(window, Qt::Key_Escape);
                clickItem(QStringLiteral("windowMaximizeButton"));
                break;
            }
            capture(QStringLiteral("appearance-dialog"));
            const int originalRadius = radiusInput->property("text").toString().toInt();
            const int originalTheme = themePicker->property("currentIndex").toInt();
            const qreal originalButtonRadius = buttonBackground->property("radius").toReal();
            const QColor originalWindowColor = window->color();
            const int nextRadius = originalRadius == 16 ? 10 : 16;
            const int nextTheme = originalTheme == 1 ? 0 : 1;
            radiusInput->setProperty("text", QString::number(nextRadius));
            QMetaObject::invokeMethod(radiusInput, "editingFinished");
            themePicker->setProperty("currentIndex", nextTheme);
            QMetaObject::invokeMethod(themePicker, "activated", Q_ARG(int, nextTheme));
            const QColor expectedColor = nextTheme == 1
                ? QColor(QStringLiteral("#e8edf5"))
                : QColor(QStringLiteral("#141619"));
            if (buttonBackground->property("radius").toReal() != nextRadius
                || window->color() != expectedColor) {
                state->passed = false;
                qWarning() << "UI smoke appearance switch did not update live"
                           << buttonBackground->property("radius") << window->color();
            }
            capture(QStringLiteral("appearance-switched"));
            radiusInput->setProperty("text", QString::number(originalRadius));
            QMetaObject::invokeMethod(radiusInput, "editingFinished");
            themePicker->setProperty("currentIndex", originalTheme);
            QMetaObject::invokeMethod(themePicker, "activated", Q_ARG(int, originalTheme));
            if (buttonBackground->property("radius").toReal() != originalButtonRadius
                || window->color() != originalWindowColor) {
                state->passed = false;
                qWarning() << "UI smoke appearance switch did not restore";
            }
            QTest::keyClick(window, Qt::Key_Escape);
            clickItem(QStringLiteral("windowMaximizeButton"));
            break;
        }
        case 56:
            if (window->visibility() != QWindow::Maximized) {
                state->passed = false;
                qWarning() << "UI smoke maximize button did not maximize the window";
            }
            clickItem(QStringLiteral("windowMaximizeButton"));
            break;
        case 57:
            if (window->visibility() != QWindow::Windowed) {
                state->passed = false;
                qWarning() << "UI smoke maximize button did not restore the window";
            }
            clickItem(QStringLiteral("windowMinimizeButton"));
            break;
        case 58:
            if (window->visibility() != QWindow::Minimized) {
                state->passed = false;
                qWarning() << "UI smoke minimize button did not minimize the window";
            }
            window->showNormal();
            window->requestActivate();
            break;
        case 59:
            if (window->visibility() != QWindow::Windowed) {
                state->passed = false;
                qWarning() << "UI smoke did not restore from minimize";
            }
            clickItem(QStringLiteral("statusToggleRail"));
            break;
        case 60:
            if (controller.railVisible()) {
                state->passed = false;
                qWarning() << "UI smoke status bar did not collapse sidebar";
            }
            clickItem(QStringLiteral("statusToggleRail"));
            break;
        case 61:
            if (!controller.railVisible()) {
                state->passed = false;
                qWarning() << "UI smoke status bar did not expand sidebar";
            }
            clickItem(QStringLiteral("statusToggleAi"));
            break;
        case 62: {
            if (!awaitItem(QStringLiteral("aiDockResizeHandle"))) return;
            QQuickItem *handle = findVisualItem(window->contentItem(),
                                                QStringLiteral("aiDockResizeHandle"));
            QQuickItem *layout = findVisualItem(window->contentItem(),
                                                QStringLiteral("appLayout"));
            if (!handle || !layout || !controller.aiVisible()) {
                state->passed = false;
                qWarning() << "UI smoke AI resize handle is missing";
                break;
            }
            state->dockWidthBeforeResize = layout->property("dockWidth").toReal();
            const QPoint from = handle->mapToScene(QPointF(handle->width() / 2,
                                                          handle->height() / 2)).toPoint();
            const QPoint to = from - QPoint(110, 0);
            QTest::mousePress(window, Qt::LeftButton, Qt::NoModifier, from);
            for (int step = 1; step <= 10; ++step)
                QTest::mouseMove(window, from + (to - from) * step / 10, 12);
            QTest::mouseRelease(window, Qt::LeftButton, Qt::NoModifier, to);
            break;
        }
        case 63: {
            QQuickItem *layout = findVisualItem(window->contentItem(),
                                                QStringLiteral("appLayout"));
            if (!layout || layout->property("dockWidth").toReal()
                               < state->dockWidthBeforeResize + 80) {
                state->passed = false;
                qWarning() << "UI smoke AI dock did not widen after dragging";
            }
            capture(QStringLiteral("status-bar-ai-resized"));
            clickItem(QStringLiteral("statusToggleAi"));
            break;
        }
        case 64:
            if (controller.aiVisible()) {
                state->passed = false;
                qWarning() << "UI smoke status bar did not collapse AI dock";
            }
            clickItem(QStringLiteral("statusToggleAi"));
            break;
        case 65: {
            QQuickItem *layout = findVisualItem(window->contentItem(),
                                                QStringLiteral("appLayout"));
            if (!controller.aiVisible() || !layout
                || layout->property("dockWidth").toReal()
                       < state->dockWidthBeforeResize + 80) {
                state->passed = false;
                qWarning() << "UI smoke AI dock width was not restored";
            }
            controller.notifyUser(QStringLiteral("状态栏测试消息"));
            clickItem(QStringLiteral("statusMessagesButton"));
            break;
        }
        case 66: {
            QObject *popup = window->findChild<QObject *>(QStringLiteral("statusMessagesPopup"));
            QObject *bar = window->findChild<QObject *>(QStringLiteral("statusBar"));
            if (!popup || !popup->property("visible").toBool() || !bar
                || bar->property("messageCount").toInt() < 1
                || bar->property("unreadCount").toInt() != 0) {
                state->passed = false;
                qWarning() << "UI smoke status messages did not open or record toast";
            }
            capture(QStringLiteral("status-messages"));
            clickItem(QStringLiteral("statusClearMessages"));
            break;
        }
        case 67: {
            QObject *bar = window->findChild<QObject *>(QStringLiteral("statusBar"));
            if (!bar || bar->property("messageCount").toInt() != 0
                || !findVisualItem(window->contentItem(),
                                   QStringLiteral("statusMessagesEmpty"))) {
                state->passed = false;
                qWarning() << "UI smoke status messages did not clear";
            }
            QTest::keyClick(window, Qt::Key_Escape);
            break;
        }
        case 68:
            controller.setAiVisible(false);
            controller.setModule(QStringLiteral("setting"));
            break;
        case 69: {
            if (!awaitItem(QStringLiteral("settingsPage"))) return;
            QObject *settings = window->findChild<QObject *>(QStringLiteral("settingsPage"));
            if (!settings || !settings->setProperty("currentTab", AppController::SettingCharacters)) {
                state->passed = false;
                qWarning() << "UI smoke could not open character details";
            }
            break;
        }
        case 70: {
            if (!awaitItem(QStringLiteral("characterDetailsScroll"))) return;
            QQuickItem *view = findVisualItem(window->contentItem(),
                                              QStringLiteral("characterDetailsScroll"));
            QQuickItem *bar = findVisualItem(window->contentItem(),
                QStringLiteral("characterDetailsScrollVerticalScrollBar"));
            QQuickItem *thumb = bar ? findVisualItem(bar,
                QStringLiteral("scrollBarVerticalThumb")) : nullptr;
            if (!view || !bar || !thumb || !bar->parentItem()
                || view->property("rightPadding").toReal() != 0
                || std::abs((bar->x() + bar->width())
                            - bar->parentItem()->width()) > 2
                || std::abs(bar->mapToScene(QPointF(0, 0)).y()
                            - view->mapToScene(QPointF(0, 0)).y()) > 1
                || std::abs(bar->mapToScene(QPointF(0, bar->height())).y()
                            - view->mapToScene(QPointF(0, view->height())).y()) > 1
                || bar->mapToScene(QPointF(bar->width(), 0)).x()
                       - view->mapToScene(QPointF(view->width(), 0)).x() < 10
                || thumb->width() > 4) {
                state->passed = false;
                qWarning() << "UI smoke character scroll bar geometry is wrong";
            }
            capture(QStringLiteral("character-scroll-edge"));
            if (bar && thumb) {
                const QPoint hoverPoint = bar->mapToScene(QPointF(bar->width() - 2,
                                                                  thumb->height() / 2)).toPoint();
                QTest::mouseMove(window, hoverPoint);
            }
            break;
        }
        case 71: {
            QQuickItem *bar = findVisualItem(window->contentItem(),
                QStringLiteral("characterDetailsScrollVerticalScrollBar"));
            QQuickItem *thumb = bar ? findVisualItem(bar,
                QStringLiteral("scrollBarVerticalThumb")) : nullptr;
            if (!bar || !thumb || !bar->property("hovered").toBool()
                || thumb->width() < 7) {
                state->passed = false;
                qWarning() << "UI smoke character scroll bar did not expand on hover";
            }
            capture(QStringLiteral("character-scroll-hover"));
            break;
        }
        case 72: {
            QObject *settings = window->findChild<QObject *>(QStringLiteral("settingsPage"));
            if (!settings || !settings->setProperty("characterView", 1)) {
                state->passed = false;
                qWarning() << "UI smoke could not switch character details";
            }
            break;
        }
        case 73: {
            QQuickItem *oldBar = findVisualItem(window->contentItem(),
                QStringLiteral("characterDetailsScrollVerticalScrollBar"));
            if (oldBar) {
                state->passed = false;
                qWarning() << "UI smoke hidden character scroll bar remained visible";
            }
            break;
        }
        case 74:
            timer->stop();
            qInfo() << "UI smoke result" << (state->passed ? "PASS" : "FAIL");
            if (state->passed)
                clickItem(QStringLiteral("windowCloseButton"));
            else {
                *state->exitCode = 1;
                app.exit(1);
            }
            QTimer::singleShot(800, &app, [window, state, &app] {
                if (window->isVisible()) {
                    *state->exitCode = 1;
                    qWarning() << "UI smoke close button did not close the window";
                    app.exit(1);
                }
            });
            break;
        }
    });
    timer->start();
}

void runStoryUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                     AppController &controller, const QString &outputDirectory,
                     int &exitCode)
{
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window || !QDir().mkpath(outputDirectory)) {
        exitCode = 1;
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }
    struct State {
        int stage = 0;
        int retries = 0;
        bool passed = true;
        QString sceneId;
        QString eventId;
        QString parallelRelationId;
        QVariantMap draft;
    };
    auto state = std::make_shared<State>();
    auto *timer = new QTimer(window);
    timer->setInterval(300);
    const auto capture = [window, outputDirectory, state](const QString &name) {
        const QImage image = window->grabWindow();
        const QString path = QDir(outputDirectory).filePath(name + ".png");
        if (image.isNull() || !image.save(path)) {
            state->passed = false;
            qWarning() << "Story UI capture failed" << path;
        } else qInfo() << "Story UI captured" << path << image.size();
    };
    const auto click = [window, state](const QString &name) {
        QQuickItem *item = findVisualItem(window->contentItem(), name);
        if (!item || item->width() <= 0 || item->height() <= 0) {
            state->passed = false;
            qWarning() << "Story UI item unavailable" << name;
            return;
        }
        const QPoint position = item->mapToScene(QPointF(item->width() / 2, item->height() / 2)).toPoint();
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, position);
    };
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, state, window, &app, &controller, &exitCode, capture, click] {
        const auto need = [state, window](const QString &name) {
            if (findVisualItem(window->contentItem(), name)) { state->retries = 0; return true; }
            if (++state->retries > 20) {
                state->passed = false;
                qWarning() << "Story UI timed out waiting for" << name;
                state->retries = 0;
                return true;
            }
            --state->stage;
            return false;
        };
        switch (state->stage++) {
        case 0:
            controller.selectProject(QStringLiteral("p-demo"));
            controller.setModule(QStringLiteral("setting"));
            break;
        case 1: {
            if (!need(QStringLiteral("settingsPage"))) return;
            QObject *settings = window->findChild<QObject *>("settingsPage");
            if (!settings || !settings->setProperty("currentTab", AppController::SettingCharacters)
                || !settings->setProperty("characterView", 1)) state->passed = false;
            controller.setSelectedCharacterId(QStringLiteral("ling"));
            break;
        }
        case 2:
            if (!need(QStringLiteral("characterProgressionPane"))) return;
            capture(QStringLiteral("character-progression"));
            click(QStringLiteral("locateLastCharacterEvent"));
            state->stage = 100;
            break;
        case 100: {
            QQuickItem *progression = findVisualItem(window->contentItem(), QStringLiteral("characterProgressionPane"));
            QQuickItem *scroll = findVisualItem(window->contentItem(), QStringLiteral("characterProgressionScroll"));
            QQuickItem *flickable = scroll ? qobject_cast<QQuickItem *>(scroll->property("contentItem").value<QObject *>()) : nullptr;
            const QVariant data = progression ? progression->property("events") : QVariant();
            const QVariantList events = data.metaType() == QMetaType::fromType<QJSValue>()
                ? data.value<QJSValue>().toVariant().toList() : data.toList();
            const QString lastId = events.isEmpty() ? QString() : events.constLast().toMap().value("id").toString();
            QQuickItem *lastRow = findVisualItem(window->contentItem(), QStringLiteral("characterProgressionEvent-") + lastId);
            const qreal top = lastRow && flickable ? lastRow->mapToItem(flickable, QPointF()).y() : -1;
            if (!progression || !flickable || lastId.isEmpty() || !lastRow
                || progression->property("selectedEventId").toString() != lastId
                || top < -1 || top >= flickable->height()
                || flickable->property("contentY").toReal() <= 0) {
                state->passed = false;
                qWarning() << "Story UI last event did not scroll into view" << lastId << top;
            } else {
                qInfo() << "Story UI last event selected and scrolled into view" << lastId << top;
            }
            capture(QStringLiteral("character-last-event"));
            if (flickable) flickable->setProperty("contentY", 0);
            QMetaObject::invokeMethod(progression, "locateLastEvent");
            state->stage = 101;
            break;
        }
        case 101: {
            QQuickItem *scroll = findVisualItem(window->contentItem(), QStringLiteral("characterProgressionScroll"));
            QObject *flickable = scroll ? scroll->property("contentItem").value<QObject *>() : nullptr;
            if (!flickable || flickable->property("contentY").toReal() <= 0) {
                state->passed = false;
                qWarning() << "Story UI locating an already selected last event did not scroll";
            } else {
                qInfo() << "Story UI locating an already selected last event scrolled successfully";
            }
            window->findChild<QObject *>("settingsPage")->setProperty("currentTab", AppController::SettingLore);
            window->findChild<QObject *>("settingsPage")->setProperty("loreView", 1);
            state->stage = 3;
            break;
        }
        case 3:
            if (!need(QStringLiteral("loreProgressionPane"))) return;
            capture(QStringLiteral("lore-progression"));
            click(QStringLiteral("relationshipGraphTab"));
            break;
        case 4: {
            if (!need(QStringLiteral("relationshipGraphPane"))) return;
            QQuickItem *graph = findVisualItem(window->contentItem(), QStringLiteral("relationshipGraphPane"));
            if (!graph || graph->height() < 300 || graph->mapToScene(QPointF()).y() > 300)
                state->passed = false;
            capture(QStringLiteral("relationship-graph"));
            const QVariantMap first = {{"from", "ling"}, {"fromType", "character"},
                                       {"to", "s2"}, {"toType", "lore"},
                                       {"label", QStringLiteral("并列关系一")}, {"initialActive", true}};
            QVariantMap second = first;
            second.insert("label", QStringLiteral("并列关系二"));
            if (controller.createRelationType(first).isEmpty()) state->passed = false;
            state->parallelRelationId = controller.createRelationType(second);
            if (state->parallelRelationId.isEmpty()) state->passed = false;
            break;
        }
        case 5: {
            QQuickItem *graph = findVisualItem(window->contentItem(), QStringLiteral("relationshipGraphPane"));
            QQuickItem *canvas = findVisualItem(window->contentItem(), QStringLiteral("relationshipLinkCanvas"));
            if (!graph || !canvas) {
                state->passed = false;
            } else {
                const QVariant value = graph->property("edgeSegments");
                const QVariantList segments = value.metaType() == QMetaType::fromType<QJSValue>()
                    ? value.value<QJSValue>().toVariant().toList() : value.toList();
                QVariantMap second;
                for (const QVariant &entry : segments)
                    if (entry.toMap().value("id").toString() == state->parallelRelationId)
                        second = entry.toMap();
                if (second.isEmpty()) {
                    state->passed = false;
                    qWarning() << "Story UI parallel relationship line missing";
                } else {
                    const QPointF midpoint((second.value("fromX").toReal() + second.value("toX").toReal()) / 2,
                                           (second.value("fromY").toReal() + second.value("toY").toReal()) / 2);
                    QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier,
                                      canvas->mapToScene(midpoint).toPoint());
                    if (graph->property("selectedRelationId").toString() != state->parallelRelationId) {
                        state->passed = false;
                        qWarning() << "Story UI parallel relationship line cannot be selected";
                    }
                }
            }
            controller.setModule(QStringLiteral("outline"));
            break;
        }
        case 6:
            if (!need(QStringLiteral("outlineTab-1"))) return;
            click(QStringLiteral("outlineTab-1"));
            break;
        case 7: {
            if (!need(QStringLiteral("sceneAdd"))) return;
            capture(QStringLiteral("scenes-before"));
            const int count = controller.scenesForChapter("ch1").size();
            click(QStringLiteral("sceneAdd"));
            const QVariantList scenes = controller.scenesForChapter("ch1");
            if (scenes.size() != count + 1) state->passed = false;
            else {
                state->sceneId = scenes.last().toMap().value("id").toString();
                controller.addInteraction("ch1", state->sceneId);
            }
            break;
        }
        case 8:
            if (QObject *scenePane = window->findChild<QObject *>("outlineScenePane")) {
                const QVariant value = scenePane->property("scene");
                const QVariantMap scene = value.metaType() == QMetaType::fromType<QJSValue>()
                    ? value.value<QJSValue>().toVariant().toMap() : value.toMap();
                if (scene.value("id").toString() != state->sceneId) {
                    state->passed = false;
                    qWarning() << "Story UI new scene is not selected" << scene;
                }
                auto *pane = qobject_cast<QQuickItem *>(scenePane);
                auto *order = findVisualItem(window->contentItem(), QStringLiteral("sceneOrderPane"));
                auto *timeline = findVisualItem(window->contentItem(), QStringLiteral("sceneTimelineList"));
                auto *add = findVisualItem(window->contentItem(), QStringLiteral("sceneAdd"));
                auto *interaction = findVisualItem(window->contentItem(), QStringLiteral("sceneInteractionCard"));
                auto *editor = findVisualItem(window->contentItem(), QStringLiteral("sceneEditorScroll"));
                if (pane && order && timeline && add && editor && interaction) {
                    if (order->width() > pane->width() * 0.4 || editor->width() < 250
                        || editor->mapToScene(QPointF(editor->width(), 0)).x() > window->width()) {
                        state->passed = false;
                        qWarning() << "Story scene editor is clipped" << pane->width()
                                   << order->width() << editor->width();
                    }
                    const qreal listBottom = timeline->mapToScene(QPointF(0, timeline->height())).y();
                    const qreal buttonTop = add->mapToScene(QPointF(0, 0)).y();
                    if (buttonTop < listBottom || buttonTop - listBottom > 25) {
                        state->passed = false;
                        qWarning() << "Story scene add button is detached from the timeline"
                                   << listBottom << buttonTop;
                    }
                    interaction->setProperty("referencesExpanded", true);
                    auto *relationRefs = findVisualItem(window->contentItem(), QStringLiteral("sceneRelationRefs"));
                    if (!interaction->property("referencesExpanded").toBool() || !relationRefs) {
                        state->passed = false;
                        qWarning() << "Story scene relation references did not expand";
                    }
                } else state->passed = false;
            } else state->passed = false;
            capture(QStringLiteral("scenes-added"));
            click(QStringLiteral("outlineTab-2"));
            break;
        case 9: {
            if (!need(QStringLiteral("outlineChangesPane"))) return;
            QObject *changes = window->findChild<QObject *>("outlineChangesPane");
            state->draft = {{"title", QStringLiteral("场景状态变化")}, {"sceneId", state->sceneId},
                            {"effects", QVariantList{QVariantMap{{"type", "character"},
                                {"charId", "ling"}, {"field", "state"}, {"value", QStringLiteral("警觉")}}}}};
            if (!changes || !changes->setProperty("draft", state->draft)) state->passed = false;
            if (QObject *picker = window->findChild<QObject *>("changeScenePicker")) {
                if (picker->property("currentIndex").toInt() <= 0) {
                    state->passed = false;
                    qWarning() << "Story UI scene picker did not follow the draft";
                }
            } else state->passed = false;
            click(QStringLiteral("changePreview"));
            break;
        }
        case 10: {
            QObject *changes = window->findChild<QObject *>("outlineChangesPane");
            const QVariant result = changes ? changes->property("reviewResult") : QVariant();
            const QVariantMap review = result.metaType() == QMetaType::fromType<QJSValue>()
                ? result.value<QJSValue>().toVariant().toMap() : result.toMap();
            if (!review.value("valid").toBool()) {
                state->passed = false;
                qWarning() << "Story UI preview did not validate" << review;
            }
            capture(QStringLiteral("changes-preview"));
            if (!controller.confirmChange("ch1", state->draft)) state->passed = false;
            const QVariantList events = controller.storyEvents("character", "ling");
            if (events.isEmpty()) state->passed = false;
            else state->eventId = events.last().toMap().value("id").toString();
            break;
        }
        case 11: {
            capture(QStringLiteral("changes-confirmed"));
            if (QObject *changes = window->findChild<QObject *>("outlineChangesPane")) {
                if (!QMetaObject::invokeMethod(changes, "showLedger")) state->passed = false;
                capture(QStringLiteral("changes-ledger"));
                click(QStringLiteral("eventDiff-") + state->eventId);
                QMetaObject::invokeMethod(changes, "showLedger");
                capture(QStringLiteral("changes-ledger-expanded"));
            } else state->passed = false;
            controller.setModule(QStringLiteral("setting"));
            QObject *settings = window->findChild<QObject *>("settingsPage");
            if (settings) {
                settings->setProperty("currentTab", AppController::SettingCharacters);
                settings->setProperty("characterView", 1);
            } else state->passed = false;
            break;
        }
        case 12: {
            if (!need(QStringLiteral("characterProgressionPane"))) return;
            QObject *progression = window->findChild<QObject *>("characterProgressionPane");
            if (!progression || !progression->setProperty("selectedEventId", state->eventId))
                state->passed = false;
            break;
        }
        case 13: {
            QObject *progression = window->findChild<QObject *>("characterProgressionPane");
            const QVariant current = progression ? progression->property("afterState") : QVariant();
            const QVariantMap snapshot = current.metaType() == QMetaType::fromType<QJSValue>()
                ? current.value<QJSValue>().toVariant().toMap() : current.toMap();
            if (snapshot.value("state").toString() != QStringLiteral("警觉")) state->passed = false;
            capture(QStringLiteral("character-event"));
            controller.setModule(QStringLiteral("chapter"));
            controller.setWritingPosition(state->sceneId);
            break;
        }
        case 14: {
            if (!need(QStringLiteral("writingPositionPicker"))) return;
            QQuickItem *picker = findVisualItem(window->contentItem(), QStringLiteral("writingPositionPicker"));
            if (!picker || picker->property("currentIndex").toInt() <= 0
                || controller.writingPosition() != state->sceneId) state->passed = false;
            capture(QStringLiteral("chapter-writing-position"));
            controller.setModule(QStringLiteral("project"));
            break;
        }
        case 15: {
            if (!need(QStringLiteral("projectPage"))) return;
            QObject *project = window->findChild<QObject *>("projectPage");
            if (!project || !project->setProperty("viewIndex", 1)) state->passed = false;
            break;
        }
        case 16: {
            if (!need(QStringLiteral("dashboardOpenPerson"))) return;
            capture(QStringLiteral("project-dashboard"));
            QObject *dashboard = window->findChild<QObject *>("projectDashboard");
            const QVariant boardValue = dashboard ? dashboard->property("board") : QVariant();
            const QVariantMap board = boardValue.metaType() == QMetaType::fromType<QJSValue>()
                ? boardValue.value<QJSValue>().toVariant().toMap() : boardValue.toMap();
            if (board.value("eventCount").toInt() != controller.dashboardData().value("eventCount").toInt())
                state->passed = false;
            QQuickItem *button = findVisualItem(window->contentItem(), QStringLiteral("dashboardOpenPerson"));
            if (!button || !QMetaObject::invokeMethod(button, "clicked")) state->passed = false;
            break;
        }
        case 17: {
            if (!need(QStringLiteral("settingsPage"))) return;
            QObject *settings = window->findChild<QObject *>("settingsPage");
            if (controller.module() != QStringLiteral("setting") || !settings
                || settings->property("currentTab").toInt() != AppController::SettingCharacters
                || settings->property("characterView").toInt() != 1
                || controller.selectedCharacterId().isEmpty()) state->passed = false;
            controller.setModule(QStringLiteral("ideas"));
            break;
        }
        case 18:
            if (!need(QStringLiteral("ideasPage"))) return;
            capture(QStringLiteral("ideas-inbox"));
            timer->stop();
            qInfo() << "Story UI smoke result" << (state->passed ? "PASS" : "FAIL");
            if (!state->passed) exitCode = 1;
            window->close();
            app.quit();
            break;
        }
    });
    timer->start();
}

void runWelcomeUiSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                       AppController &controller, const QString &outputDirectory,
                       int &exitCode)
{
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window || !QDir().mkpath(outputDirectory)) {
        exitCode = 1;
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }

    struct State {
        int stage = 0;
        int waits = 0;
        int frames = 0;
        bool passed = true;
        bool underlineChecked = false;
        bool underlineMoving = false;
        bool segmentedChecked = false;
        bool segmentedMoving = false;
    };
    auto state = std::make_shared<State>();
    auto *timer = new QTimer(window);
    timer->setInterval(180);
    const auto item = [window](const char *name) {
        return findVisualItem(window->contentItem(), QString::fromLatin1(name));
    };
    const auto child = [item](const char *page, const char *name) {
        QQuickItem *parent = item(page);
        return parent ? parent->findChild<QQuickItem *>(QString::fromLatin1(name)) : nullptr;
    };
    const auto click = [window, item](const char *name) {
        QQuickItem *target = item(name);
        if (!target) return false;
        const QPoint point = target->mapToScene(QPointF(target->width() / 2,
                                                         target->height() / 2)).toPoint();
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, point);
        return true;
    };
    const auto capture = [window, outputDirectory](const char *name) {
        const QImage image = window->grabWindow();
        return !image.isNull() && image.save(QDir(outputDirectory).filePath(
            QString::fromLatin1(name) + QStringLiteral(".png")));
    };
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, state, window, &app, &controller, &exitCode,
                      item, child, click, capture] {
        QQuickItem *layout = item("appLayout");
        const auto need = [state, item](const char *name) {
            if (item(name)) return true;
            if (++state->waits > 25) {
                state->passed = false;
                qWarning() << "Welcome UI item unavailable" << name;
            }
            return false;
        };
        if (!layout || state->waits > 25) {
            state->passed = false;
            state->stage = 14;
        }
        switch (state->stage) {
        case 0:
            if (!need("welcomeIdeas")) return;
            state->passed &= layout->property("welcomeVisible").toBool()
                && !item("leftSideBar") && capture("welcome-works")
                && click("welcomeIdeas");
            break;
        case 1: {
            if (!need("welcomeIdeasPage")) return;
            state->passed &= layout->property("inboxVisible").toBool()
                && !item("leftSideBar") && capture("welcome-inbox");
            if (QQuickItem *welcome = item("welcomePage"))
                welcome->setProperty("viewIndex", 0);
            break;
        }
        case 2:
            if (!need("welcomeContinue")) return;
            state->passed &= click("welcomeContinue");
            break;
        case 3:
            if (!need("projectPage")) return;
            if (!child("projectPage", "underlineSelectionLine")) {
                if (++state->waits <= 25) return;
                state->passed = false;
                qWarning() << "Underline selection item unavailable";
                break;
            }
            if (!child("projectPage", "underlineSelectionLine")->property("ready").toBool()) {
                if (++state->waits <= 25) return;
                state->passed = false;
                qWarning() << "Underline selection did not initialize";
                break;
            }
            if (++state->frames < 3) return;
            if (!need("sidebar-nav-ideas")) return;
            state->passed &= !layout->property("welcomeVisible").toBool()
                && !item("projectPicker") && capture("project-workbench");
            if (QQuickItem *line = child("projectPage", "underlineSelectionLine")) {
                const qreal start = line->x();
                QObject::connect(line, &QQuickItem::xChanged, window, [state, line, start] {
                    const qreal target = line->property("targetX").toReal();
                    state->underlineMoving |= line->property("ready").toBool()
                        && line->x() > start + 1 && line->x() < target - 1;
                });
                item("projectPage")->setProperty("viewIndex", 1);
                QTimer::singleShot(90, window, [state, line, start] {
                    const qreal target = line->property("targetX").toReal();
                    state->underlineMoving |= line->property("ready").toBool()
                        && line->x() > start + 1 && line->x() < target - 1;
                    state->underlineChecked = true;
                });
            }
            break;
        case 4:
            if (!state->underlineChecked) {
                if (++state->waits <= 25) return;
                qWarning() << "Underline animation sample unavailable";
            }
            state->passed &= state->underlineMoving && click("sidebar-nav-ideas");
            break;
        case 5:
            if (!need("ideasPage")) return;
            if (layout->property("shownModule").toString() != QStringLiteral("ideas")) {
                if (++state->waits <= 25) return;
                qWarning() << "Welcome UI ideas did not settle"
                           << controller.module() << layout->property("shownModule");
            }
            state->passed &= !layout->property("welcomeVisible").toBool()
                && item("leftSideBar")
                && layout->property("shownModule").toString() == QStringLiteral("ideas")
                && capture("workspace-inbox") && click("sidebar-nav-project");
            break;
        case 6:
            if (layout->property("shownModule").toString() != QStringLiteral("project")) {
                if (++state->waits <= 25) return;
                qWarning() << "Welcome UI project return did not settle"
                           << controller.module() << layout->property("shownModule");
            }
            state->passed &= layout->property("shownModule").toString() == QStringLiteral("project")
                && click("sidebar-nav-outline");
            break;
        case 7:
            if (!item("outlinePage") || !child("outlinePage", "segmentedSelection")
                    || layout->property("shownModule").toString() != QStringLiteral("outline")) {
                if (++state->waits <= 25) return;
                qWarning() << "Welcome UI outline did not settle"
                           << controller.module() << layout->property("shownModule")
                           << bool(item("outlinePage"))
                           << bool(child("outlinePage", "segmentedSelection"));
                state->passed = false;
                break;
            }
            if (++state->frames < 6) return;
            if (QQuickItem *selection = child("outlinePage", "segmentedSelection")) {
                const qreal start = selection->x();
                item("outlinePage")->setProperty("tier", 0);
                QTimer::singleShot(90, window, [state, selection, start] {
                    const qreal target = selection->property("targetX").toReal();
                    state->segmentedMoving = selection->property("ready").toBool()
                        && selection->x() < start - 1 && selection->x() > target + 1;
                    state->segmentedChecked = true;
                });
            }
            break;
        case 8:
            if (!state->segmentedChecked) {
                if (++state->waits <= 25) return;
                qWarning() << "Segmented animation sample unavailable";
            }
            state->passed &= state->segmentedMoving && click("sidebar-nav-project");
            break;
        case 9:
            if (layout->property("shownModule").toString() != QStringLiteral("project")) return;
            state->passed &= click("titleFileMenu");
            break;
        case 10:
            if (!need("titleSwitchProject-p2")) return;
            state->passed &= click("titleSwitchProject-p2");
            break;
        case 11:
            if (controller.currentProjectId() != QStringLiteral("p2")) {
                if (++state->waits <= 25) return;
                qWarning() << "Welcome UI project switch did not settle"
                           << controller.currentProjectId();
            }
            state->passed &= controller.currentProjectId() == QStringLiteral("p2")
                && click("titleFileMenu");
            break;
        case 12:
            if (!need("titleWelcomeMenuItem")) return;
            state->passed &= click("titleWelcomeMenuItem");
            break;
        case 13:
            state->passed &= layout->property("welcomeVisible").toBool()
                && !item("leftSideBar") && capture("returned-welcome");
            break;
        }
        if (!state->passed || state->stage >= 13) {
            timer->stop();
            qInfo() << "Welcome UI smoke result" << (state->passed ? "PASS" : "FAIL")
                    << "at stage" << state->stage;
            if (!state->passed) exitCode = 1;
            window->close();
            app.quit();
            return;
        }
        state->waits = 0;
        ++state->stage;
    });
    timer->start();
}

void runNavigationSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                        AppController &controller, int &exitCode, bool waitForWarmup)
{
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    QQuickItem *layout = window
        ? findVisualItem(window->contentItem(), QStringLiteral("appLayout")) : nullptr;
    if (!window || !layout) {
        exitCode = 1;
        qWarning() << "Navigation smoke could not find the window or layout";
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }

    const QStringList targets = {QStringLiteral("setting"), QStringLiteral("outline"),
                                 QStringLiteral("chapter"), QStringLiteral("review"),
                                 QStringLiteral("project"), QStringLiteral("ideas"),
                                 QStringLiteral("setting"), QStringLiteral("outline"),
                                 QStringLiteral("chapter"), QStringLiteral("review"),
                                 QStringLiteral("project"), QStringLiteral("ideas")};
    struct NavigationState {
        QElapsedTimer elapsed;
        int index = -1;
        qint64 maxFirstMs = 0;
        qint64 maxCachedMs = 0;
    };
    auto state = std::make_shared<NavigationState>();
    state->elapsed.start();
    auto *timer = new QTimer(window);
    timer->setInterval(10);
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, state, layout, window, &app, &controller, &exitCode,
                      targets, waitForWarmup] {
        const QString shown = layout->property("shownModule").toString();
        const QString loaderName = shown == QStringLiteral("setting")
            ? QStringLiteral("settingsLoader") : shown + QStringLiteral("Loader");
        QQuickItem *shownLoader = findVisualItem(window->contentItem(),
                                                 loaderName);
        if (!shownLoader || !shownLoader->property("active").toBool()
            || shownLoader->property("status").toInt() != 1) {
            if (state->index < 0 && state->elapsed.elapsed() < 2000) return;
            timer->stop();
            exitCode = 1;
            qWarning() << "Navigation smoke found no ready visible page" << shown;
            app.exit(1);
            return;
        }
        if (state->index < 0) {
            if (!window->isExposed()) {
                if (state->elapsed.elapsed() < 2000) return;
                timer->stop();
                exitCode = 1;
                qWarning() << "Navigation smoke window was not exposed";
                app.exit(1);
                return;
            }
            if (waitForWarmup) {
                bool allReady = true;
                for (const QString &module : targets) {
                    if (module == QStringLiteral("setting") || module == QStringLiteral("ideas")) continue;
                    const QString name = module == QStringLiteral("setting")
                        ? QStringLiteral("settingsLoader") : module + QStringLiteral("Loader");
                    QObject *loader = window->findChild<QObject *>(name);
                    allReady &= loader && loader->property("status").toInt() == 1;
                }
                if (!allReady) {
                    if (state->elapsed.elapsed() < 5000) return;
                    timer->stop();
                    exitCode = 1;
                    qWarning() << "Navigation smoke warmup timed out";
                    app.exit(1);
                    return;
                }
            }
            state->index = 0;
            state->elapsed.restart();
            controller.setModule(targets.at(0));
            return;
        }
        if (shown != targets.at(state->index)) {
            if (state->elapsed.elapsed() <= 2000) return;
            timer->stop();
            exitCode = 1;
            qWarning() << "Navigation smoke timed out" << targets.at(state->index);
            app.exit(1);
            return;
        }

        const qint64 milliseconds = state->elapsed.elapsed();
        qInfo() << "Navigation switch" << targets.at(state->index)
                << milliseconds << "ms" << (state->index < 6 ? "first" : "cached");
        if (state->index < 6)
            state->maxFirstMs = std::max(state->maxFirstMs, milliseconds);
        else
            state->maxCachedMs = std::max(state->maxCachedMs, milliseconds);
        if (++state->index == targets.size()) {
            timer->stop();
            for (const QString &module : targets) {
                const QString cachedLoaderName = module == QStringLiteral("setting")
                    ? QStringLiteral("settingsLoader") : module + QStringLiteral("Loader");
                QObject *loader = window->findChild<QObject *>(cachedLoaderName);
                if (!loader || !loader->property("active").toBool()
                    || loader->property("item").isNull()) {
                    exitCode = 1;
                    qWarning() << "Navigation smoke lost cached page" << module;
                    app.exit(1);
                    return;
                }
            }
            qInfo() << "Navigation smoke result PASS; maximum first/cached switch"
                    << state->maxFirstMs << state->maxCachedMs << "ms";
            window->close();
            return;
        }
        state->elapsed.restart();
        controller.setModule(targets.at(state->index));
    });
    timer->start();
}

void runCharacterSwitchSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                            AppController &controller, int &exitCode)
{
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window) {
        exitCode = 1;
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }
    window->resize(1380, 881);

    struct Sample {
        int mode = 0;
        bool repeat = false;
        QString id;
        double clickToFrameMs = 0;
        double worstFrameGapMs = 0;
        int frames = 0;
    };
    struct State {
        QElapsedTimer clock;
        QStringList ids;
        QVector<Sample> samples;
        QString targetId;
        int phase = 0;
        int mode = 0;
        int step = 0;
        int frames = 0;
        qint64 readyAtNs = 0;
        qint64 clickNs = 0;
        qint64 selectedNs = 0;
        qint64 firstFrameNs = -1;
        qint64 lastFrameNs = 0;
        qint64 worstFrameGapNs = 0;
        bool lastEventScrollChecked = false;
    };
    auto state = std::make_shared<State>();
    state->clock.start();

    auto *renderTimer = new QTimer(window);
    renderTimer->setTimerType(Qt::PreciseTimer);
    renderTimer->setInterval(16);
    QObject::connect(renderTimer, &QTimer::timeout, window, [window] { window->update(); });
    renderTimer->start();

    QObject::connect(window, &QQuickWindow::frameSwapped, window,
                     [window, state] {
        const qint64 timestamp = state->clock.nsecsElapsed();
        QMetaObject::invokeMethod(window, [state, timestamp] {
            const qint64 previous = state->lastFrameNs;
            state->lastFrameNs = timestamp;
            if (state->phase != 3) return;
            if (timestamp >= state->clickNs && previous >= state->clickNs - 50000000LL)
                state->worstFrameGapNs = std::max(state->worstFrameGapNs, timestamp - previous);
            if (timestamp < state->selectedNs) return;
            ++state->frames;
            if (state->firstFrameNs < 0) state->firstFrameNs = timestamp;
        }, Qt::QueuedConnection);
    }, Qt::DirectConnection);

    auto *timer = new QTimer(window);
    timer->setTimerType(Qt::PreciseTimer);
    timer->setInterval(5);
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, renderTimer, state, window, &app, &controller, &exitCode] {
        const qint64 now = state->clock.nsecsElapsed();
        const auto stop = [&](bool passed) {
            timer->stop();
            renderTimer->stop();
            if (!passed) exitCode = 1;
            qInfo() << "Character switch smoke result" << (passed ? "PASS" : "FAIL");
            window->close();
            app.quit();
        };
        const auto fail = [&](const QString &message) {
            qWarning().noquote() << "Character switch smoke failed:" << message;
            stop(false);
        };
        if (now > 30000000000LL) {
            fail(QStringLiteral("overall timeout"));
            return;
        }
        if (state->phase == 0) {
            controller.selectProject(QStringLiteral("p-demo"));
            controller.setModule(QStringLiteral("setting"));
            state->phase = 1;
            return;
        }

        QObject *settings = window->findChild<QObject *>("settingsPage");
        if (state->phase == 1) {
            if (!window->isExposed() || !settings) return;
            settings->setProperty("currentTab", AppController::SettingCharacters);
            settings->setProperty("characterView", 0);
            struct Candidate {
                QString id;
                int eventCount = 0;
                qsizetype profileChars = 0;
            };
            QVector<Candidate> candidates;
            for (const QVariant &value : controller.storyNodes()) {
                const QVariantMap node = value.toMap();
                if (node.value("type").toString() != QStringLiteral("character")) continue;
                const QString id = node.value("id").toString();
                const QVariantMap profile = controller.characterById(id);
                qsizetype profileChars = 0;
                for (auto field = profile.cbegin(); field != profile.cend(); ++field)
                    if (field.value().metaType() == QMetaType::fromType<QString>())
                        profileChars += field.value().toString().size();
                candidates.append({id, static_cast<int>(controller.storyEvents(QStringLiteral("character"), id).size()),
                                   profileChars});
            }
            std::sort(candidates.begin(), candidates.end(), [](const Candidate &left, const Candidate &right) {
                if (left.eventCount != right.eventCount) return left.eventCount > right.eventCount;
                return left.profileChars > right.profileChars;
            });
            if (candidates.size() < 3 || candidates.first().eventCount < 2) {
                fail(QStringLiteral("demo project lacks data-rich character samples"));
                return;
            }
            const int targetCount = std::min(3, static_cast<int>(candidates.size()) - 1);
            for (int index = 0; index < targetCount; ++index) {
                const Candidate &candidate = candidates.at(index);
                state->ids.append(candidate.id);
                qInfo().noquote() << QStringLiteral("Character sample id=%1 events=%2 profileChars=%3")
                    .arg(candidate.id).arg(candidate.eventCount).arg(candidate.profileChars);
            }
            controller.setSelectedCharacterId(candidates.at(targetCount).id);
            state->readyAtNs = now + 300000000LL;
            state->phase = 2;
            return;
        }
        if (!settings) {
            fail(QStringLiteral("settings page disappeared"));
            return;
        }
        if (state->phase == 2) {
            const QString id = state->ids.at(state->step % state->ids.size());
            QQuickItem *pane = findVisualItem(window->contentItem(),
                                              QStringLiteral("settingsCharacterPane"));
            QQuickItem *row = findVisualItem(window->contentItem(),
                                             QStringLiteral("characterRow-") + id);
            QQuickItem *progression = state->mode == 1
                ? findVisualItem(window->contentItem(), QStringLiteral("characterProgressionPane"))
                : nullptr;
            if (!pane || !row || row->width() <= 0 || row->height() <= 0
                || (state->mode == 1 && !progression)) {
                if (now - state->readyAtNs > 2000000000LL)
                    fail(QStringLiteral("character row or pane unavailable: ") + id);
                return;
            }
            if (now < state->readyAtNs) return;
            state->targetId = id;
            state->frames = 0;
            state->firstFrameNs = -1;
            state->worstFrameGapNs = 0;
            const QPoint position = row->mapToScene(
                QPointF(row->width() / 2, row->height() / 2)).toPoint();
            state->clickNs = state->clock.nsecsElapsed();
            QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, position);
            state->selectedNs = state->clock.nsecsElapsed();
            if (controller.selectedCharacterId() != id) {
                fail(QStringLiteral("click did not select: ") + id);
                return;
            }
            state->phase = 3;
            return;
        }
        if (state->phase == 4) {
            if (now < state->readyAtNs) return;
            QQuickItem *progression = findVisualItem(window->contentItem(),
                QStringLiteral("characterProgressionPane"));
            QQuickItem *list = findVisualItem(window->contentItem(),
                QStringLiteral("characterProgressionEventList"));
            const QVariantList events = controller.storyEvents(QStringLiteral("character"), state->targetId);
            const QString lastId = events.isEmpty() ? QString()
                : events.constLast().toMap().value("id").toString();
            QQuickItem *row = findVisualItem(window->contentItem(),
                QStringLiteral("characterProgressionEvent-") + lastId);
            const qreal top = row && list ? row->mapToItem(list, QPointF()).y() : -1;
            if (!progression || !list || lastId.isEmpty() || !row
                || progression->property("selectedEventId").toString() != lastId
                || top < -1 || top >= list->height()
                || list->property("contentY").toReal() <= 0) {
                if (now - state->readyAtNs < 1000000000LL) return;
                fail(QStringLiteral("last progression event was not visible after locating: ") + lastId);
                return;
            }
            state->lastEventScrollChecked = true;
            state->phase = 3;
            return;
        }
        if (state->firstFrameNs < 0) {
            if (now - state->clickNs > 2000000000LL)
                fail(QStringLiteral("no frame after selecting: ") + state->targetId);
            return;
        }
        if (now - state->clickNs < 300000000LL) return;

        QQuickItem *pane = findVisualItem(window->contentItem(),
                                          QStringLiteral("settingsCharacterPane"));
        const QVariant selected = pane ? pane->property("selectedCharacter") : QVariant();
        const QVariantMap character = selected.metaType() == QMetaType::fromType<QJSValue>()
            ? selected.value<QJSValue>().toVariant().toMap() : selected.toMap();
        QQuickItem *progression = state->mode == 1
            ? findVisualItem(window->contentItem(), QStringLiteral("characterProgressionPane"))
            : nullptr;
        if (character.value("id").toString() != state->targetId
            || (state->mode == 1
                && (!progression || progression->property("characterId").toString() != state->targetId))) {
            fail(QStringLiteral("visible detail did not update: ") + state->targetId);
            return;
        }
        if (state->mode == 1) {
            const QVariant value = progression->property("events");
            const QVariantList events = value.metaType() == QMetaType::fromType<QJSValue>()
                ? value.value<QJSValue>().toVariant().toList() : value.toList();
            const QVariantList expected = controller.storyEvents(QStringLiteral("character"), state->targetId);
            if (events.size() != expected.size() || events.isEmpty()) {
                fail(QStringLiteral("progression event count did not update: ") + state->targetId);
                return;
            }
            if (state->step == 0 && !state->lastEventScrollChecked) {
                QQuickItem *list = findVisualItem(window->contentItem(),
                    QStringLiteral("characterProgressionEventList"));
                if (!list || !list->setProperty("contentY", 0)
                    || !QMetaObject::invokeMethod(progression, "locateLastEvent")) {
                    fail(QStringLiteral("cannot locate last progression event"));
                    return;
                }
                state->readyAtNs = now + 50000000LL;
                state->phase = 4;
                return;
            }
        }
        const Sample sample {
            state->mode, state->step >= state->ids.size(), state->targetId,
            (state->firstFrameNs - state->clickNs) / 1000000.0,
            state->worstFrameGapNs / 1000000.0, state->frames
        };
        state->samples.append(sample);
        qInfo().noquote() << QStringLiteral(
            "Character switch mode=%1 visit=%2 id=%3 clickDispatch=%4ms frameWait=%5ms clickToFrame=%6ms worstFrameGap=%7ms frames=%8")
            .arg(sample.mode == 0 ? QStringLiteral("initial")
                 : sample.mode == 1 ? QStringLiteral("progression")
                                    : QStringLiteral("initial-after-progression"))
            .arg(sample.repeat ? QStringLiteral("repeat") : QStringLiteral("first"))
            .arg(sample.id)
            .arg((state->selectedNs - state->clickNs) / 1000000.0, 0, 'f', 1)
            .arg((state->firstFrameNs - state->selectedNs) / 1000000.0, 0, 'f', 1)
            .arg(sample.clickToFrameMs, 0, 'f', 1)
            .arg(sample.worstFrameGapMs, 0, 'f', 1)
            .arg(sample.frames);
        if (++state->step == state->ids.size() * 2) {
            state->step = 0;
            if (++state->mode == 3) {
                for (int mode = 0; mode < 3; ++mode) {
                    for (int repeat = 0; repeat < 2; ++repeat) {
                        QVector<double> times;
                        double worstGap = 0;
                        for (const Sample &entry : state->samples) {
                            if (entry.mode != mode || entry.repeat != (repeat != 0)) continue;
                            times.append(entry.clickToFrameMs);
                            worstGap = std::max(worstGap, entry.worstFrameGapMs);
                        }
                        std::sort(times.begin(), times.end());
                        qInfo().noquote() << QStringLiteral(
                            "Character switch summary mode=%1 visit=%2 medianClickToFrame=%3ms maxClickToFrame=%4ms worstFrameGap=%5ms")
                            .arg(mode == 0 ? QStringLiteral("initial")
                                 : mode == 1 ? QStringLiteral("progression")
                                             : QStringLiteral("initial-after-progression"))
                            .arg(repeat ? QStringLiteral("repeat") : QStringLiteral("first"))
                            .arg(times.at(times.size() / 2), 0, 'f', 1)
                            .arg(times.constLast(), 0, 'f', 1)
                            .arg(worstGap, 0, 'f', 1);
                    }
                }
                stop(true);
                return;
            }
            settings->setProperty("characterView", state->mode == 1 ? 1 : 0);
            state->readyAtNs = now + 300000000LL;
        } else {
            state->readyAtNs = now + 50000000LL;
        }
        state->phase = 2;
    });
    timer->start();
}

void runWelcomeRapidOpenSmoke(QGuiApplication &app, QQmlApplicationEngine &engine,
                              AppController &controller, int &exitCode)
{
    QQuickWindow *window = engine.rootObjects().isEmpty()
        ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window) {
        exitCode = 1;
        QTimer::singleShot(0, &app, [&app] { app.exit(1); });
        return;
    }

    struct State {
        QElapsedTimer clock;
        int stage = 0;
        qint64 firstPageSeenMs = -1;
        qint64 secondClickMs = -1;
    };
    auto state = std::make_shared<State>();
    state->clock.start();
    const int initialDelayMs = qEnvironmentVariableIntValue("MOYU_WELCOME_OPEN_DELAY_MS");
    const int returnDelayMs = qEnvironmentVariableIntValue("MOYU_WELCOME_RETURN_DELAY_MS");
    auto *timer = new QTimer(window);
    timer->setInterval(8);
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, state, initialDelayMs, returnDelayMs, window, &app, &controller, &exitCode] {
        const auto finish = [timer, state, window, &app, &exitCode](bool passed) {
            timer->stop();
            exitCode = passed ? 0 : 1;
            qInfo() << "Welcome rapid open result" << (passed ? "PASS" : "FAIL")
                    << "elapsedMs" << state->clock.elapsed()
                    << "secondOpenMs" << (state->secondClickMs < 0 ? -1
                                           : state->clock.elapsed() - state->secondClickMs);
            window->close();
            app.quit();
        };
        if (state->clock.elapsed() > 10000) {
            qWarning() << "Welcome rapid open timed out at stage" << state->stage;
            finish(false);
            return;
        }
        if (!window->isExposed()) return;
        if (state->stage == 0 || state->stage == 2) {
            if (state->stage == 0 && state->clock.elapsed() < initialDelayMs) return;
            const QString id = state->stage == 0 ? QStringLiteral("p-demo")
                                                  : QStringLiteral("p2");
            QQuickItem *row = findVisualItem(window->contentItem(),
                                             QStringLiteral("welcomeProjectRow-") + id);
            if (!row || row->width() <= 0 || row->height() <= 0) return;
            const QPoint point = row->mapToScene(QPointF(row->width() / 2,
                                                          row->height() / 2)).toPoint();
            qInfo() << "Welcome rapid open click" << id << state->clock.elapsed() << "ms";
            if (state->stage == 2) {
                state->secondClickMs = state->clock.elapsed();
                for (const char *name : {"projectLoader", "settingsLoader", "outlineLoader",
                                         "chapterLoader", "reviewLoader", "ideasLoader"}) {
                    QObject *loader = window->findChild<QObject *>(QString::fromLatin1(name));
                    if (loader)
                        qInfo() << "Welcome rapid open pending loader" << name
                                << loader->property("active") << loader->property("status");
                }
            }
            ++state->stage;
            QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, point);
            return;
        }
        QObject *layout = window->findChild<QObject *>("appLayout");
        const QString expected = state->stage == 1 ? QStringLiteral("p-demo")
                                                     : QStringLiteral("p2");
        if (!layout || layout->property("welcomeVisible").toBool()
            || controller.currentProjectId() != expected
            || !findVisualItem(window->contentItem(), QStringLiteral("projectPage")))
            return;
        if (state->stage == 1) {
            if (state->firstPageSeenMs < 0)
                state->firstPageSeenMs = state->clock.elapsed();
            if (state->clock.elapsed() - state->firstPageSeenMs < returnDelayMs)
                return;
            if (!QMetaObject::invokeMethod(layout, "showWelcome")) {
                finish(false);
                return;
            }
            state->stage = 2;
            return;
        }
        finish(true);
    });
    timer->start();
}
