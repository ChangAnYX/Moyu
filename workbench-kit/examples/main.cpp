#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QTimer>
#include <QDir>
#include <QFileInfo>
#include <QQuickWindow>
#include <QQuickStyle>
#include <QJsonDocument>
#include <QDebug>
#include "WorkbenchController.h"

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle("Basic");
    app.setApplicationName("WorkbenchKitPlayground");
    const auto arguments = app.arguments();
    const bool selfTest = arguments.contains("--self-test");
    const QString layoutPath = QDir(QCoreApplication::applicationDirPath()).filePath("workbench-layout.json");
    QQmlApplicationEngine engine;
    QStringList warnings;
    QObject::connect(&engine, &QQmlEngine::warnings, &app, [&](const QList<QQmlError> &errors) {
        for (const auto &error : errors) warnings << error.toString();
    });
    engine.rootContext()->setContextProperty("selfTestMode", selfTest);
    engine.rootContext()->setContextProperty("layoutFilePath", layoutPath);
    engine.rootContext()->setContextProperty("restoreSavedLayout", !selfTest && QFileInfo::exists(layoutPath));
    engine.loadFromModule("WorkbenchKit.Playground", "Main");
    if (engine.rootObjects().isEmpty()) return 2;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    auto *controller = window->findChild<WorkbenchController *>("workbenchController");
    if (!controller) return 3;
    if (selfTest) {
        auto *timer = new QTimer(&app); timer->setInterval(180);
        auto step = std::make_shared<int>(0);
        auto content = std::make_shared<QPointer<QObject>>();
        QObject::connect(timer, &QTimer::timeout, &app, [&, step, content, timer] {
            auto check = [&](bool ok, const QString &message) {
                if (!ok) { qCritical().noquote() << "FAIL:" << message << controller->lastError(); timer->stop(); app.exit(10); }
                else qInfo().noquote() << "PASS:" << message;
                return ok;
            };
            if (!check(controller->validate().isEmpty(), "layout invariants")) return;
            switch ((*step)++) {
            case 0:
                *content = controller->contentItem("timeline");
                if (!check(bool(*content), "timeline content created")) return;
                (*content)->setProperty("note", "state-survives-dock"); (*content)->setProperty("counter", 42);
                if (!check(controller->floatItem("view", "timeline", 90, 90), "float single ToolView")) return;
                break;
            case 1:
                if (!check(controller->contentItem("timeline") == *content && (*content)->property("counter").toInt() == 42, "content identity and state across windows")) return;
                if (!check(controller->hideHost(controller->floatingIds().first()), "close means hide")) return;
                break;
            case 2:
                if (!check(controller->isHidden("timeline") && controller->contentItem("timeline") == *content, "hidden ToolView retained")) return;
                if (!check(controller->openTool("timeline"), "reopen floating ToolView")) return;
                break;
            case 3:
                if (!check(controller->dockGroup(controller->groupForTool("timeline")), "explicit dock back to main")) return;
                break;
            case 4:
                if (!check(controller->moveTool("timeline", "explorer"), "merge into stacked group")) return;
                controller->setCollapsed("files", true); controller->setCollapsed("outline", false);
                break;
            case 5:
                if (!check(controller->split("view", "outline", controller->slotForGroup("explorer"), "bottom"), "split nested layout")) return;
                break;
            case 6:
                controller->toggleMaximized("explorer"); break;
            case 7:
                controller->toggleMaximized("explorer"); controller->setMetric("bottomSpan", "full"); break;
            case 8:
                if (!check((*content)->property("note").toString() == "state-survives-dock", "input preserved after split and maximize")) return;
                controller->resetLayout(); break;
            default:
                if (!check(controller->visibleViews("explorer").size() == 3, "default group restored")) return;
                if (!check(warnings.isEmpty(), "no QML runtime warnings: " + warnings.join("\n"))) return;
                qInfo() << "WORKBENCHKIT_QML_SELF_TEST_OK";
                timer->stop(); app.exit(0); break;
            }
        });
        timer->start();
        QTimer::singleShot(15000, &app, [&] { qCritical() << "Self-test timeout"; app.exit(20); });
    }
    const auto captureIndex = arguments.indexOf("--capture");
    if (captureIndex >= 0 && captureIndex + 1 < arguments.size()) {
        const auto path = arguments[captureIndex + 1];
        QTimer::singleShot(1500, &app, [window, path] { qInfo() << "CAPTURE" << window->grabWindow().save(path); });
    }
    const auto quitIndex = arguments.indexOf("--quit-after");
    if (quitIndex >= 0 && quitIndex + 1 < arguments.size()) QTimer::singleShot(arguments[quitIndex + 1].toInt(), &app, &QCoreApplication::quit);
    const auto result = app.exec();
    controller->releaseContents();
    return result;
}
