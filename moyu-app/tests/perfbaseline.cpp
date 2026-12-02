#include "uisnapshot.h"

#include "application/appcontroller.h"

#include <QElapsedTimer>
#include <QGuiApplication>
#include <QMetaObject>
#include <QPointer>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <QTimer>
#include <QDebug>
#include <algorithm>
#include <memory>

namespace {
QQuickItem *visibleItem(QQuickItem *parent, const QString &name)
{
    if (!parent || !parent->isVisible()) return nullptr;
    if (parent->objectName() == name) return parent;
    for (QQuickItem *child : parent->childItems())
        if (QQuickItem *found = visibleItem(child, name)) return found;
    return nullptr;
}

struct Action {
    QString name;
    QString target;
    QString pane;
    QString module;
    int tab = -1;
    bool graphPoint = false;
};

struct BaselineState {
    QElapsedTimer clock;
    int index = 0;
    int phase = 0;
    int frames = 0;
    qint64 projectReadyNs = 0;
    qint64 settingsPrewarmReadyNs = 0;
    bool prewarmReported = false;
    qint64 projectSwitchNs = 0;
    qint64 projectSwitchDispatchDoneNs = 0;
    qint64 projectPageReadyNs = 0;
    qint64 projectSwitchFirstFrameNs = 0;
    QPointer<QObject> oldSettingsPage;
    qint64 settleUntilNs = 0;
    qint64 clickNs = 0;
    qint64 dispatchDoneNs = 0;
    qint64 firstFrameNs = 0;
    qint64 contentReadyNs = 0;
    qint64 contentFrameNs = 0;
    qint64 lastFrameNs = 0;
    qint64 worstIdleFrameGapNs = 0;
    qint64 worstFrameGapNs = 0;
};
}

void runPerformanceBaseline(QGuiApplication &app, QQmlApplicationEngine &engine,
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
    const bool prewarmedScenario = app.arguments().contains(
        QStringLiteral("--performance-baseline-prewarmed"));
    const bool prewarmEnabled = qEnvironmentVariable("MOYU_SETTINGS_PREWARM", "1")
        != QStringLiteral("0");

    const QVector<Action> actions = {
        {"enter-demo", "welcomeProjectRow-p-demo", "projectPage", "project"},
        {"open-settings", "sidebar-nav-setting", "settingsCharacterPane", "setting",
         AppController::SettingCharacters},
        {"lore-first", "settingsLoreTab", "settingsLorePane", "setting",
         AppController::SettingLore},
        {"graph-first", "relationshipGraphTab", "relationshipGraphPane", "setting",
         AppController::SettingRelationships},
        {"graph-start-point", {}, "relationshipGraphPane", "setting",
         AppController::SettingRelationships, true},
        {"character-cached", "settingsCharacterTab", "settingsCharacterPane", "setting",
         AppController::SettingCharacters},
        {"lore-cached", "settingsLoreTab", "settingsLorePane", "setting",
         AppController::SettingLore},
        {"graph-cached", "relationshipGraphTab", "relationshipGraphPane", "setting",
         AppController::SettingRelationships},
        {"character-repeat", "settingsCharacterTab", "settingsCharacterPane", "setting",
         AppController::SettingCharacters}
    };
    auto state = std::make_shared<BaselineState>();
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
            if (state->phase == 0 && state->index == 1 && state->projectReadyNs
                && previous >= state->projectReadyNs)
                state->worstIdleFrameGapNs = std::max(state->worstIdleFrameGapNs,
                                                       timestamp - previous);
            if (state->phase == 3 && state->projectPageReadyNs
                && timestamp >= state->projectPageReadyNs && !state->projectSwitchFirstFrameNs)
                state->projectSwitchFirstFrameNs = timestamp;
            if (state->phase != 2 || timestamp < state->clickNs) return;
            if (previous >= state->clickNs - 50000000LL)
                state->worstFrameGapNs = std::max(state->worstFrameGapNs,
                                                  timestamp - previous);
            if (timestamp >= state->dispatchDoneNs && !state->firstFrameNs)
                state->firstFrameNs = timestamp;
            if (state->contentReadyNs && timestamp >= state->contentReadyNs
                && !state->contentFrameNs)
                state->contentFrameNs = timestamp;
            ++state->frames;
        }, Qt::QueuedConnection);
    }, Qt::DirectConnection);

    auto *timer = new QTimer(window);
    timer->setTimerType(Qt::PreciseTimer);
    timer->setInterval(5);
    QObject::connect(timer, &QTimer::timeout, window,
                     [timer, renderTimer, state, window, &app, &controller,
                      &exitCode, actions, prewarmedScenario, prewarmEnabled] {
        const qint64 now = state->clock.nsecsElapsed();
        const auto finish = [&](bool passed, const QString &message = {}) {
            timer->stop();
            renderTimer->stop();
            if (!passed) {
                exitCode = 1;
                qWarning().noquote() << "Performance baseline failed:" << message;
            }
            qInfo() << "Performance baseline result" << (passed ? "PASS" : "FAIL");
            window->close();
            app.quit();
        };
        if (now > 45000000000LL) {
            finish(false, QStringLiteral("overall timeout"));
            return;
        }

        if (state->phase == 3) {
            if (now - state->projectSwitchNs > 10000000000LL) {
                QObject *settings = window->findChild<QObject *>("settingsPage");
                QObject *loader = window->findChild<QObject *>("settingsLoader");
                QObject *layout = window->findChild<QObject *>("appLayout");
                qWarning().noquote() << QStringLiteral(
                    "PERF_PREWARM resetState project=%1 shown=%2 oldAlive=%3 settings=%4 complete=%5 loaderActive=%6 loaderStatus=%7 pending=%8")
                    .arg(controller.currentProjectId(),
                         layout ? layout->property("shownModule").toString() : QString())
                    .arg(bool(state->oldSettingsPage)).arg(bool(settings))
                    .arg(settings && settings->property("prewarmComplete").toBool())
                    .arg(loader && loader->property("active").toBool())
                    .arg(loader ? loader->property("status").toInt() : -1)
                    .arg(layout && layout->property("settingsCacheResetPending").toBool());
                finish(false, QStringLiteral("settings cache did not rebuild for new project"));
                return;
            }
            QObject *settings = window->findChild<QObject *>("settingsPage");
            QQuickItem *layout = visibleItem(window->contentItem(), QStringLiteral("appLayout"));
            const bool projectShown = controller.currentProjectId() == QStringLiteral("p2")
                && layout && layout->property("shownModule").toString() == QStringLiteral("project");
            if (projectShown && !state->projectPageReadyNs)
                state->projectPageReadyNs = now;
            if (projectShown && state->projectSwitchFirstFrameNs
                && !state->oldSettingsPage
                && (prewarmEnabled ? settings && settings->property("prewarmComplete").toBool()
                                   : !settings)) {
                qInfo().noquote() << QStringLiteral(
                    "PERF_PREWARM projectSwitchDispatchMs=%1 projectFrameMs=%2 cacheSettledMs=%3")
                    .arg((state->projectSwitchDispatchDoneNs - state->projectSwitchNs) / 1000000.0,
                         0, 'f', 1)
                    .arg((state->projectSwitchFirstFrameNs - state->projectSwitchNs) / 1000000.0,
                         0, 'f', 1)
                    .arg((now - state->projectSwitchNs) / 1000000.0, 0, 'f', 1);
                finish(true);
            }
            return;
        }

        const Action &action = actions.at(state->index);
        QQuickItem *layout = visibleItem(window->contentItem(), QStringLiteral("appLayout"));
        if (state->phase == 0) {
            if (prewarmedScenario && state->index == 1) {
                QObject *settings = window->findChild<QObject *>("settingsPage");
                if (prewarmEnabled && settings
                    && settings->property("prewarmComplete").toBool()
                    && !state->settingsPrewarmReadyNs)
                    state->settingsPrewarmReadyNs = now;
                if (now - state->projectReadyNs < 3500000000LL) return;
                if (prewarmEnabled && (!settings || !settings->property("prewarmComplete").toBool()))
                    return;
                if (!state->prewarmReported) {
                    qInfo().noquote() << QStringLiteral(
                        "PERF_PREWARM enabled=%1 readyAfterProjectMs=%2 waitedAfterProjectMs=%3 worstIdleFrameGapMs=%4")
                        .arg(prewarmEnabled)
                        .arg(prewarmEnabled
                            ? (state->settingsPrewarmReadyNs - state->projectReadyNs) / 1000000.0 : -1.0,
                             0, 'f', 1)
                        .arg((now - state->projectReadyNs) / 1000000.0, 0, 'f', 1)
                        .arg(state->worstIdleFrameGapNs / 1000000.0, 0, 'f', 1);
                    state->prewarmReported = true;
                }
            }
            const bool targetReady = action.graphPoint
                ? visibleItem(window->contentItem(), action.pane) != nullptr
                : visibleItem(window->contentItem(), action.target) != nullptr;
            if (!window->isExposed() || !layout || !targetReady) return;
            state->settleUntilNs = now + 120000000LL;
            state->phase = 1;
            return;
        }
        if (state->phase == 1) {
            if (now < state->settleUntilNs) return;
            state->clickNs = state->clock.nsecsElapsed();
            if (action.graphPoint) {
                QQuickItem *graph = visibleItem(window->contentItem(), action.pane);
                if (!graph || !graph->setProperty("timelineAnchor", "start")) {
                    finish(false, QStringLiteral("cannot select graph start point"));
                    return;
                }
            } else {
                QQuickItem *target = visibleItem(window->contentItem(), action.target);
                if (!target || target->width() <= 0 || target->height() <= 0) {
                    finish(false, QStringLiteral("target unavailable: ") + action.target);
                    return;
                }
                const QPoint point = target->mapToScene(
                    QPointF(target->width() / 2, target->height() / 2)).toPoint();
                QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, point);
            }
            state->dispatchDoneNs = state->clock.nsecsElapsed();
            state->firstFrameNs = 0;
            state->contentReadyNs = 0;
            state->contentFrameNs = 0;
            state->worstFrameGapNs = 0;
            state->frames = 0;
            state->phase = 2;
            return;
        }

        if (now - state->clickNs > 6000000000LL) {
            finish(false, QStringLiteral("action timeout: ") + action.name);
            return;
        }
        QQuickItem *pane = visibleItem(window->contentItem(), action.pane);
        QObject *settings = window->findChild<QObject *>("settingsPage");
        const bool ready = pane && layout->property("shownModule").toString() == action.module
            && controller.currentProjectId() == QStringLiteral("p-demo")
            && !layout->property("welcomeVisible").toBool()
            && (action.tab < 0 || (settings
                && settings->property("currentTab").toInt() == action.tab))
            && (!action.graphPoint
                || pane->property("timelineAnchor").toString() == QStringLiteral("start"));
        if (ready && !state->contentReadyNs) state->contentReadyNs = now;
        if (!state->firstFrameNs || !state->contentFrameNs
            || now - state->clickNs < 250000000LL) return;

        const auto milliseconds = [state](qint64 timestamp) {
            return (timestamp - state->clickNs) / 1000000.0;
        };
        qInfo().noquote() << QStringLiteral(
            "PERF_UI action=%1 source=%2 dispatchMs=%3 firstFrameMs=%4 "
            "contentReadyMs=%5 contentFrameMs=%6 worstFrameGapMs=%7 frames=%8")
            .arg(action.name, action.graphPoint ? QStringLiteral("property")
                                                : QStringLiteral("click"))
            .arg((state->dispatchDoneNs - state->clickNs) / 1000000.0, 0, 'f', 1)
            .arg(milliseconds(state->firstFrameNs), 0, 'f', 1)
            .arg(milliseconds(state->contentReadyNs), 0, 'f', 1)
            .arg(milliseconds(state->contentFrameNs), 0, 'f', 1)
            .arg(state->worstFrameGapNs / 1000000.0, 0, 'f', 1)
            .arg(state->frames);
        if (state->index == 0)
            state->projectReadyNs = now;
        if (++state->index == actions.size()) {
            if (prewarmedScenario) {
                state->oldSettingsPage = window->findChild<QObject *>("settingsPage");
                state->projectSwitchNs = state->clock.nsecsElapsed();
                state->phase = 3;
                controller.setModule(QStringLiteral("project"));
                controller.selectProject(QStringLiteral("p2"));
                state->projectSwitchDispatchDoneNs = state->clock.nsecsElapsed();
                return;
            }
            finish(true);
            return;
        }
        state->phase = 0;
    });
    timer->start();
}
