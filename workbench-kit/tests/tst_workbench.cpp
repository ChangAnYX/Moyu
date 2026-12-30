#include <QtTest>
#include <QTemporaryDir>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QFile>
#include <QRandomGenerator>
#include "WorkbenchController.h"

class WorkbenchTest : public QObject {
    Q_OBJECT
    void populate(WorkbenchController &dock) {
        QVERIFY(dock.registerTool({{"id", "files"}, {"title", "文件"}, {"defaultArea", "left"}, {"defaultGroup", "explorer"}}));
        QVERIFY(dock.registerTool({{"id", "timeline"}, {"title", "时间线"}, {"defaultArea", "left"}, {"defaultGroup", "explorer"}}));
        QVERIFY(dock.registerTool({{"id", "outline"}, {"defaultArea", "left"}, {"defaultGroup", "explorer"}}));
        QVERIFY(dock.registerTool({{"id", "search"}, {"defaultArea", "left"}}));
        QVERIFY(dock.registerTool({{"id", "output"}, {"defaultArea", "bottom"}}));
        QVERIFY(dock.registerTool({{"id", "properties"}, {"defaultArea", "right"}}));
        dock.initialize(); QVERIFY2(dock.validate().isEmpty(), qPrintable(dock.validate().join(";")));
    }
private slots:
    void registration() {
        WorkbenchController dock;
        QVERIFY(!dock.registerTool({{"id", ""}}));
        QVERIFY(dock.registerTool({{"id", "a"}}));
        QVERIFY(!dock.registerTool({{"id", "a"}}));
        QVERIFY(!dock.registerTool({{"id", "bad"}, {"defaultArea", "top"}}));
        dock.initialize(); QVERIFY(!dock.registerTool({{"id", "late"}}));
        QCOMPARE(dock.tools().size(), 1);
    }
    void groupingAndSplitting() {
        WorkbenchController dock; populate(dock);
        QCOMPARE(dock.visibleViews("explorer").size(), 3);
        const auto slot = dock.slotForGroup("explorer");
        QVERIFY(dock.split("view", "timeline", slot, "right"));
        QVERIFY(dock.groupForTool("timeline") != "explorer");
        QVERIFY(dock.moveTool("timeline", "explorer", 0));
        QCOMPARE(dock.group("explorer")["views"].toStringList().first(), "timeline");
        QVERIFY(dock.mergeGroup("search", "explorer"));
        QCOMPARE(dock.visibleViews("explorer").size(), 4);
        QVERIFY(dock.moveToArea("view", "search", "right"));
        QCOMPARE(dock.areaForGroup(dock.groupForTool("search")), "right");
        QVERIFY(dock.validate().isEmpty());
    }
    void invalidOperationsAreAtomic() {
        WorkbenchController dock; populate(dock);
        const auto before = dock.snapshot();
        QVERIFY(!dock.split("group", "properties", dock.slotForGroup("properties"), "left"));
        QCOMPARE(dock.snapshot(), before);
        QVERIFY(!dock.moveTool("files", "missing")); QCOMPARE(dock.snapshot(), before);
        QVERIFY(!dock.moveToArea("view", "files", "top")); QCOMPARE(dock.snapshot(), before);
        QVERIFY(!dock.restore({{"version", 99}})); QCOMPARE(dock.snapshot(), before);
    }
    void hideFloatAndDock() {
        WorkbenchController dock; populate(dock);
        const auto defaultSlot = dock.slotForGroup("explorer");
        QVERIFY(dock.floatItem("view", "timeline", 50, 50));
        QCOMPARE(dock.floatingIds().size(), 1);
        const auto group = dock.groupForTool("timeline");
        const auto host = dock.hostForGroup(group); QVERIFY(host != "main");
        QVERIFY(dock.hideHost(host)); QVERIFY(dock.isHidden("timeline")); QVERIFY(!dock.hostVisible(host));
        QVERIFY(dock.openTool("timeline")); QVERIFY(dock.hostVisible(host));
        QVERIFY(dock.dockGroup(group)); QCOMPARE(dock.hostForGroup(group), "main");
        QCOMPARE(dock.slotForGroup(group), defaultSlot); QVERIFY(dock.floatingIds().isEmpty());
        dock.setCollapsed("files", true); QVERIFY(dock.isCollapsed("files"));
        QVERIFY(dock.hideTool("files")); QVERIFY(dock.openTool("files")); QVERIFY(dock.isCollapsed("files"));
        dock.resetLayout(); QCOMPARE(dock.visibleViews("explorer").size(), 3);
    }
    void capabilities() {
        WorkbenchController dock;
        QVERIFY(dock.registerTool({{"id", "fixed"}, {"movable", false}, {"closable", false}, {"floatable", false}}));
        dock.initialize(); const auto before = dock.snapshot();
        QVERIFY(!dock.hideTool("fixed")); QVERIFY(!dock.moveToArea("view", "fixed", "right")); QVERIFY(!dock.floatItem("view", "fixed"));
        QCOMPARE(dock.snapshot(), before);
    }
    void persistenceAndRegistrationChanges() {
        WorkbenchController dock; populate(dock); QTemporaryDir dir(QDir::currentPath() + "/workbench-test-XXXXXX"); QVERIFY(dir.isValid());
        QVERIFY(dock.floatItem("view", "timeline", 99999, 99999));
        dock.setMetric("bottomSpan", "full"); dock.setCollapsed("files", true);
        const auto path = dir.filePath("layout.json"); QVERIFY(dock.save(path));
        WorkbenchController restored; populate(restored); QVERIFY(restored.load(path));
        QVERIFY(restored.isCollapsed("files")); QCOMPARE(restored.metric("bottomSpan").toString(), "full");
        QVERIFY(restored.hostInfo(restored.floatingIds().first())["x"].toInt() < 99999);
        WorkbenchController changed;
        QVERIFY(changed.registerTool({{"id", "files"}})); QVERIFY(changed.registerTool({{"id", "new"}, {"defaultArea", "right"}})); changed.initialize();
        QVERIFY2(changed.load(path), qPrintable(changed.lastError())); QVERIFY(changed.validate().isEmpty()); QVERIFY(!changed.groupForTool("new").isEmpty());
        QFile corrupt(path); QVERIFY(corrupt.open(QIODevice::WriteOnly)); corrupt.write("{broken"); corrupt.close();
        const auto before = restored.snapshot(); QVERIFY(!restored.load(path)); QCOMPARE(restored.snapshot(), before);
    }
    void contentLifetime() {
        QQmlEngine engine; QQmlComponent component(&engine);
        component.setData("import QtQuick\nItem { property string note: \"initial\"; property int counter: 0 }", QUrl());
        QVERIFY2(component.isReady(), qPrintable(component.errorString()));
        WorkbenchController dock;
        QVERIFY(dock.registerTool({{"id", "a"}}, &component)); dock.initialize();
        QVERIFY2(dock.validate().isEmpty(), qPrintable(dock.lastError()));
        QQuickWindow mainWindow, floating; QQuickItem mainHost(mainWindow.contentItem()), floatingHost(floating.contentItem());
        mainHost.setSize({200, 150}); floatingHost.setSize({300, 200});
        QPointer<QObject> item = dock.attachView("a", &mainHost); QVERIFY(item);
        item->setProperty("note", "中文状态"); item->setProperty("counter", 7);
        QVERIFY2(dock.floatItem("view", "a"), qPrintable(dock.lastError())); QCOMPARE(dock.attachView("a", &floatingHost), item.data());
        QCOMPARE(item->property("note").toString(), "中文状态"); QCOMPARE(item->property("counter").toInt(), 7);
        QVERIFY(dock.hideTool("a")); QVERIFY(item); QVERIFY(dock.openTool("a"));
        QCOMPARE(dock.attachView("a", &mainHost), item.data());
        dock.releaseContents(); QVERIFY(item.isNull());
    }
    void deterministicCommandSequence() {
        WorkbenchController dock; populate(dock); QRandomGenerator random(20261230);
        const QStringList ids{"files", "timeline", "outline", "search", "output", "properties"};
        for (int i = 0; i < 250; ++i) {
            const auto id = ids[random.bounded(ids.size())]; const auto target = ids[random.bounded(ids.size())];
            switch (random.bounded(7)) {
            case 0: dock.moveTool(id, dock.groupForTool(target)); break;
            case 1: dock.moveToArea("view", id, QStringList{"left", "right", "bottom"}[random.bounded(3)]); break;
            case 2: dock.split("view", id, dock.slotForGroup(dock.groupForTool(target)), random.bounded(2) ? "right" : "bottom"); break;
            case 3: dock.floatItem("view", id, 100, 100); break;
            case 4: dock.dockGroup(dock.groupForTool(id)); break;
            case 5: dock.hideTool(id); break;
            case 6: dock.openTool(id); break;
            }
            QVERIFY2(dock.validate().isEmpty(), qPrintable(QString::number(i) + ": " + dock.validate().join(";")));
        }
    }
};
QTEST_MAIN(WorkbenchTest)
#include "tst_workbench.moc"
