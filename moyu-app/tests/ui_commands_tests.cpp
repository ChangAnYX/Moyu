#include <QGuiApplication>
#include <QJSValue>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QUrl>

#include <stdexcept>
#include <cstdio>

#ifdef _MSC_VER
#include <crtdbg.h>
#endif

class UiStateMock final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString module READ module WRITE setModule NOTIFY moduleChanged)
    Q_PROPERTY(QString currentProjectId READ currentProjectId WRITE setCurrentProjectId
                   NOTIFY currentProjectIdChanged)
    Q_PROPERTY(bool railVisible READ railVisible WRITE setRailVisible NOTIFY railVisibleChanged)
    Q_PROPERTY(bool aiVisible READ aiVisible WRITE setAiVisible NOTIFY aiVisibleChanged)
public:
    QString module() const { return m_module; }
    QString currentProjectId() const { return m_projectId; }
    bool railVisible() const { return m_railVisible; }
    bool aiVisible() const { return m_aiVisible; }

    void setModule(const QString &value) {
        if (m_module == value) return;
        m_module = value;
        emit moduleChanged();
    }
    void setCurrentProjectId(const QString &value) {
        if (m_projectId == value) return;
        m_projectId = value;
        emit currentProjectIdChanged();
    }
    void setRailVisible(bool value) {
        if (m_railVisible == value) return;
        m_railVisible = value;
        emit railVisibleChanged();
    }
    void setAiVisible(bool value) {
        if (m_aiVisible == value) return;
        m_aiVisible = value;
        emit aiVisibleChanged();
    }
signals:
    void moduleChanged();
    void currentProjectIdChanged();
    void railVisibleChanged();
    void aiVisibleChanged();
private:
    QString m_module = QStringLiteral("project");
    QString m_projectId = QStringLiteral("project-a");
    bool m_railVisible = true;
    bool m_aiVisible = false;
};

static void check(bool condition, const char *message)
{
    if (!condition) throw std::runtime_error(message);
}

int main(int argc, char *argv[])
{
#ifdef _MSC_VER
    _CrtSetReportMode(_CRT_ASSERT, _CRTDBG_MODE_FILE);
    _CrtSetReportFile(_CRT_ASSERT, _CRTDBG_FILE_STDERR);
#endif
    QGuiApplication app(argc, argv);
    try {
        UiStateMock state;
        QQmlEngine engine;
        QQmlEngine::setObjectOwnership(&state, QQmlEngine::CppOwnership);
        qmlRegisterSingletonType(QUrl::fromLocalFile(QStringLiteral(UI_COMMANDS_FILE)),
                                 "CommandsTest", 1, 0, "UiCommands");
        QQmlComponent component(&engine);
        component.setData("import QtQml\nimport CommandsTest 1.0\n"
                          "QtObject { property var commands: UiCommands }", QUrl());
        check(component.status() == QQmlComponent::Ready, "Command fixture did not load");
        std::unique_ptr<QObject> root(component.create());
        check(root != nullptr, "Command fixture did not instantiate");
        QObject *commands = root->property("commands").value<QObject *>();
        check(commands != nullptr, "Command singleton unavailable");
        QJSValue object = engine.newQObject(commands);
        auto call = [&](const QString &method, const QJSValueList &args = {}) {
            const QJSValue result = object.property(method).callWithInstance(object, args);
            if (result.isError())
                std::fprintf(stderr, "QML %s: %s\n", qPrintable(method),
                             qPrintable(result.toString()));
            check(!result.isError(), "Command method raised a JavaScript error");
            return result;
        };

        call(QStringLiteral("attach"), {engine.newQObject(&state)});
        check(!commands->property("canGoBack").toBool(), "Initial back stack is not empty");
        check(call(QStringLiteral("executeCommand"), {QStringLiteral("nav.setting")}).toBool(),
              "Settings navigation failed");
        call(QStringLiteral("recordNavigation"), {state.module()});
        check(state.module() == QLatin1String("setting")
                  && commands->property("canGoBack").toBool(), "Navigation history missing");
        check(call(QStringLiteral("goBack")).toBool()
                  && state.module() == QLatin1String("project")
                  && !commands->property("canGoBack").toBool(), "Back navigation failed");

        call(QStringLiteral("executeCommand"), {QStringLiteral("nav.outline")});
        call(QStringLiteral("recordNavigation"), {state.module()});
        check(call(QStringLiteral("revertFailedNavigation"), {0}).toBool()
                  && state.module() == QLatin1String("project")
                  && !commands->property("canGoBack").toBool(),
              "Failed-page navigation was not rolled back");

        call(QStringLiteral("setQuery"), {QStringLiteral("nav.chapter")});
        QJSValue results = object.property("results");
        check(results.property("length").toInt() == 1
                  && results.property(0).property("id").toString() == QLatin1String("nav.chapter"),
              "Command search returned the wrong result");
        state.setCurrentProjectId({});
        check(!call(QStringLiteral("executeCommand"), {QStringLiteral("nav.chapter")}).toBool(),
              "Project navigation was allowed without a project");
        call(QStringLiteral("setQuery"), {QStringLiteral("nav.ideas")});
        results = object.property("results");
        check(results.property("length").toInt() == 1,
              "Global ideas command disappeared without a project");

        check(call(QStringLiteral("executeCommand"), {QStringLiteral("layout.ai")}).toBool()
                  && state.aiVisible(), "Layout command failed");
        return 0;
    } catch (const std::exception &error) {
        std::fprintf(stderr, "ui_commands_tests: %s\n", error.what());
        return 1;
    }
}

#include "ui_commands_tests.moc"
