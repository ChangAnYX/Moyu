#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QStandardPaths>

#include "application/themestore.h"
#include "controller/ControllerFactory.h"
#include "controller/GenericController.h"
#include "controller/IdeaController.h"
#include "controller/ProjectController.h"
#include "controller/StoryController.h"
#include "controller/TimelineController.h"
#include "controller/VersionController.h"
#include "controller/WritingController.h"
#include "domain/StoryTimeline.h"
#include "runtimer/ApplicationRuntime.h"
#include "service/store/conn/SqliteConnection.h"
#include "ui/diagnostics/fpsmonitor.h"
#include "ui/platform/windowframe.h"

int main(int argc, char *argv[])
{
    QQuickWindow::setDefaultAlphaBuffer(true);
    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("墨语"));
    QGuiApplication::setOrganizationName(QStringLiteral("Moyu"));
    if (app.arguments().contains(QStringLiteral("--test-data")))
        QStandardPaths::setTestModeEnabled(true);

    ApplicationRuntime runtime;
    if (!runtime.params().registerModule(QStringLiteral("store"),
            {{QStringLiteral("databasePath"), {QString{}}}})
        || !runtime.params().load())
        qFatal("Parameter initialization failed: %s", qPrintable(runtime.params().error()));
    if (!SqliteConnection::configurePath(runtime.params().get<QString>(
            QStringLiteral("store"), QStringLiteral("databasePath"))))
        qFatal("SQLite connection was already initialized with another path");

    ControllerFactory controllers(runtime);
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "GenericController", &controllers.generic());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "ProjectController", &controllers.project());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "IdeaController", &controllers.idea());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "WritingController", &controllers.writing());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "StoryController", &controllers.story());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "TimelineController", &controllers.timeline());
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "VersionController", &controllers.version());

    StoryTimeline storyTimeline;
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "StoryTimeline", &storyTimeline);

    ThemeStore themeStore;
    ThemeStoreQml::instance = &themeStore;
    FpsMonitor fpsMonitor;
    FpsMonitorQml::instance = &fpsMonitor;
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "ThemeStore", &themeStore);
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "FpsMonitor", &fpsMonitor);
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, [] { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule("MoyuApp", "Main");
    if (!engine.rootObjects().isEmpty()) {
        if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first())) {
            installWindowFrame(window);
            window->setMinimumSize(QSize(1100, 680));
            window->show();
            fpsMonitor.attachWindow(window);
        }
    }
    const int result = app.exec();
    SqliteConnection::shutdown();
    return result;
}
