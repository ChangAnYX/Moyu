#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QQuickStyle>
#include <QTemporaryDir>
#include <cstdio>
#include <memory>

#include "application/appcontroller.h"
#include "application/workspacecommands.h"
#include "application/themestore.h"
#include "controller/ControllerFactory.h"
#include "controller/IdeaController.h"
#include "controller/ProjectController.h"
#include "runtimer/ApplicationRuntime.h"
#include "service/store/conn/SqliteConnection.h"
#include "ui/diagnostics/fpsmonitor.h"
#include "ui/platform/windowframe.h"
#ifdef MOYU_UI_SMOKE
#include "tests/uisnapshot.h"
#include "tests/storesmoke.h"
#include "tests/paramsmoke.h"
#endif

namespace {
void stderrMessageHandler(QtMsgType, const QMessageLogContext &, const QString &message)
{
    const QByteArray utf8 = message.toUtf8();
    std::fwrite(utf8.constData(), 1, static_cast<size_t>(utf8.size()), stderr);
    std::fputc('\n', stderr);
    std::fflush(stderr);
}
}

int main(int argc, char *argv[])
{
    if (qEnvironmentVariableIsSet("MOYU_STDERR_LOG"))
        qInstallMessageHandler(stderrMessageHandler);
    QQuickWindow::setDefaultAlphaBuffer(true);
    QGuiApplication app(argc, argv);
    // Custom control backgrounds and content items require a non-native style.
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("墨语"));
    QGuiApplication::setOrganizationName(QStringLiteral("Moyu"));

#ifdef MOYU_UI_SMOKE
    if (app.arguments().contains(QStringLiteral("--store-smoke")))
        return runStoreSmoke() ? 0 : 1;
    if (app.arguments().contains(QStringLiteral("--param-smoke")))
        return runParamSmoke() ? 0 : 1;
#endif

    ApplicationRuntime runtime;
    if (!runtime.params().registerModule(QStringLiteral("store"),
            {{QStringLiteral("databasePath"), {QString{}}}})
        || !runtime.params().load())
        qFatal("Parameter initialization failed: %s", qPrintable(runtime.params().error()));
    if (!SqliteConnection::configurePath(runtime.params().get<QString>(
            QStringLiteral("store"), QStringLiteral("databasePath"))))
        qFatal("SQLite connection was already initialized with another path");
    ControllerFactory controllers(runtime);
    ProjectController &projectController = controllers.project();
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "ProjectController", &projectController);
    IdeaController &ideaController = controllers.idea();
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "IdeaController", &ideaController);
    AppController controller(nullptr, &projectController);
    WorkspaceCommands workspaceCommands(controller);
    FpsMonitor fpsMonitor;
#ifdef MOYU_UI_SMOKE
    if (app.arguments().contains(QStringLiteral("--model-smoke")))
        return runModelSmoke(controller) ? 0 : 1;
    const bool welcomeSmoke = app.arguments().contains(QStringLiteral("--welcome-ui-smoke-dir"));
    const bool rapidWelcomeSmoke = app.arguments().contains(QStringLiteral("--welcome-rapid-open-smoke"));
    const bool performanceBaseline = app.arguments().contains(
        QStringLiteral("--performance-baseline"))
        || app.arguments().contains(QStringLiteral("--performance-baseline-prewarmed"));
    const bool smokeRun = welcomeSmoke || rapidWelcomeSmoke
        || app.arguments().contains(QStringLiteral("--ui-smoke-dir"))
        || app.arguments().contains(QStringLiteral("--story-ui-smoke-dir"))
        || app.arguments().contains(QStringLiteral("--navigation-smoke"))
        || app.arguments().contains(QStringLiteral("--navigation-smoke-warm"))
        || app.arguments().contains(QStringLiteral("--character-switch-smoke"))
        || performanceBaseline;
#else
    const bool smokeRun = false;
#endif
    std::unique_ptr<QTemporaryDir> smokeThemeDirectory;
    if (smokeRun)
        smokeThemeDirectory = std::make_unique<QTemporaryDir>();
    if (smokeThemeDirectory && !smokeThemeDirectory->isValid())
        return 1;
    ThemeStore themeStore(smokeThemeDirectory
                              ? smokeThemeDirectory->filePath(QStringLiteral("theme.json"))
                              : QString{});
    QQmlApplicationEngine engine;
    const bool settingsPrewarmEnabled = qEnvironmentVariable("MOYU_SETTINGS_PREWARM", "1")
        != QStringLiteral("0");
#ifdef MOYU_UI_SMOKE
    engine.setInitialProperties({{QStringLiteral("startupWelcome"),
                                  welcomeSmoke || rapidWelcomeSmoke || performanceBaseline || !smokeRun},
                                 {QStringLiteral("settingsPrewarmEnabled"), settingsPrewarmEnabled}});
#else
    engine.setInitialProperties({{QStringLiteral("startupWelcome"), true},
                                 {QStringLiteral("settingsPrewarmEnabled"), settingsPrewarmEnabled}});
#endif
    AppControllerQml::instance = &controller;
    WorkspaceCommandsQml::instance = &workspaceCommands;
    ThemeStoreQml::instance = &themeStore;
    FpsMonitorQml::instance = &fpsMonitor;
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
#ifdef MOYU_UI_SMOKE
    int smokeExitCode = 0;
    const int welcomeSmokeArgument = app.arguments().indexOf(QStringLiteral("--welcome-ui-smoke-dir"));
    if (welcomeSmokeArgument >= 0 && welcomeSmokeArgument + 1 < app.arguments().size())
        runWelcomeUiSmoke(app, engine, controller, app.arguments().at(welcomeSmokeArgument + 1), smokeExitCode);
    if (rapidWelcomeSmoke)
        runWelcomeRapidOpenSmoke(app, engine, controller, smokeExitCode);
    const int smokeArgument = app.arguments().indexOf(QStringLiteral("--ui-smoke-dir"));
    if (smokeArgument >= 0 && smokeArgument + 1 < app.arguments().size())
        runUiSmoke(app, engine, controller, app.arguments().at(smokeArgument + 1), smokeExitCode);
    const int storySmokeArgument = app.arguments().indexOf(QStringLiteral("--story-ui-smoke-dir"));
    if (storySmokeArgument >= 0 && storySmokeArgument + 1 < app.arguments().size())
        runStoryUiSmoke(app, engine, controller,
                        app.arguments().at(storySmokeArgument + 1), smokeExitCode);
    const bool navigationSmoke = app.arguments().contains(QStringLiteral("--navigation-smoke"));
    const bool warmNavigationSmoke = app.arguments().contains(
        QStringLiteral("--navigation-smoke-warm"));
    if (navigationSmoke || warmNavigationSmoke)
        runNavigationSmoke(app, engine, controller, smokeExitCode, warmNavigationSmoke);
    if (app.arguments().contains(QStringLiteral("--character-switch-smoke")))
        runCharacterSwitchSmoke(app, engine, controller, smokeExitCode);
    if (performanceBaseline)
        runPerformanceBaseline(app, engine, controller, smokeExitCode);
#endif
    const int eventLoopExitCode = app.exec();
#ifdef MOYU_UI_SMOKE
    if (smokeExitCode != 0) return smokeExitCode;
#endif
    return eventLoopExitCode;
}
