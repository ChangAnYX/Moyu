#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <cstdio>
#include "app/appcontroller.h"
#include "app/workspacecommands.h"
#include "ui/diagnostics/fpsmonitor.h"
#include "ui/platform/windowframe.h"
#ifdef MOYU_UI_SMOKE
#include "tests/uisnapshot.h"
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
    QGuiApplication::setApplicationDisplayName(QStringLiteral("墨语"));
    QGuiApplication::setOrganizationName(QStringLiteral("Moyu"));

    AppController controller;
    WorkspaceCommands workspaceCommands(controller);
    FpsMonitor fpsMonitor;
#ifdef MOYU_UI_SMOKE
    if (app.arguments().contains(QStringLiteral("--model-smoke")))
        return runModelSmoke(controller) ? 0 : 1;
    const bool smokeRun = app.arguments().contains(QStringLiteral("--ui-smoke-dir"))
        || app.arguments().contains(QStringLiteral("--story-ui-smoke-dir"))
        || app.arguments().contains(QStringLiteral("--navigation-smoke"))
        || app.arguments().contains(QStringLiteral("--navigation-smoke-warm"));
#else
    const bool smokeRun = false;
#endif
    if (!smokeRun) {
        controller.selectProject(QStringLiteral("p-demo"));
        controller.setModule(QStringLiteral("setting"));
    }
    QQmlApplicationEngine engine;
    AppControllerQml::instance = &controller;
    WorkspaceCommandsQml::instance = &workspaceCommands;
    FpsMonitorQml::instance = &fpsMonitor;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, [] { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule("Moyu", "Main");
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
#endif
    const int eventLoopExitCode = app.exec();
#ifdef MOYU_UI_SMOKE
    if (smokeExitCode != 0) return smokeExitCode;
#endif
    return eventLoopExitCode;
}
