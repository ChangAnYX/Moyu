#include "workspacecommands.h"

#include "appcontroller.h"

#include <QQmlEngine>
#include <QVariantMap>

namespace {
QVariantMap command(const QString &id, const QString &title, const QString &detail)
{
    return {{QStringLiteral("id"), id}, {QStringLiteral("title"), title},
            {QStringLiteral("detail"), detail}};
}

QVariantList commandCatalog()
{
    return {
        command(QStringLiteral("nav.project"), QStringLiteral("项目"), QStringLiteral("打开项目工作台")),
        command(QStringLiteral("nav.setting"), QStringLiteral("设定"), QStringLiteral("人物、世界与资料")),
        command(QStringLiteral("nav.outline"), QStringLiteral("大纲"), QStringLiteral("查看故事结构")),
        command(QStringLiteral("nav.chapter"), QStringLiteral("章节"), QStringLiteral("继续正文创作")),
        command(QStringLiteral("nav.review"), QStringLiteral("审阅"), QStringLiteral("检查与对比版本")),
        command(QStringLiteral("nav.ideas"), QStringLiteral("灵感收件箱"), QStringLiteral("记录与整理独立灵感")),
        command(QStringLiteral("layout.sidebar"), QStringLiteral("切换侧边栏"), QStringLiteral("显示或收起左侧导航")),
        command(QStringLiteral("layout.ai"), QStringLiteral("切换 AI 协作台"), QStringLiteral("显示或收起右侧面板")),
        command(QStringLiteral("action.newProject"), QStringLiteral("新建项目"), QStringLiteral("创建一个空白项目")),
    };
}
}

WorkspaceCommands *WorkspaceCommandsQml::instance = nullptr;

WorkspaceCommands *WorkspaceCommandsQml::create(QQmlEngine *engine, QJSEngine *)
{
    Q_ASSERT(instance);
    Q_ASSERT(instance->thread() == engine->thread());
    QQmlEngine::setObjectOwnership(instance, QQmlEngine::CppOwnership);
    return instance;
}

WorkspaceCommands::WorkspaceCommands(AppController &controller, QObject *parent)
    : QObject(parent), m_controller(controller), m_lastModule(controller.currentModule()),
      m_results(commandCatalog())
{
    connect(&m_controller, &AppController::moduleChanged, this,
            &WorkspaceCommands::recordModuleChange);
}

void WorkspaceCommands::recordModuleChange()
{
    const AppController::Module next = m_controller.currentModule();
    if (next == m_lastModule)
        return;
    if (!m_restoringHistory) {
        m_backStack.append(m_lastModule);
        if (m_backStack.size() > 64)
            m_backStack.removeFirst();
        emit historyChanged();
    }
    m_lastModule = next;
}

void WorkspaceCommands::setQuery(const QString &query)
{
    if (m_query == query)
        return;
    m_query = query;
    const QString needle = query.trimmed();
    const QVariantList catalog = commandCatalog();
    if (needle.isEmpty()) {
        m_results = catalog;
    } else {
        m_results.clear();
        for (const QVariant &item : catalog) {
            const QVariantMap entry = item.toMap();
            if (entry.value(QStringLiteral("title")).toString().contains(needle, Qt::CaseInsensitive)
                || entry.value(QStringLiteral("detail")).toString().contains(needle, Qt::CaseInsensitive)
                || entry.value(QStringLiteral("id")).toString().contains(needle, Qt::CaseInsensitive)) {
                m_results.append(item);
            }
        }
    }
    emit resultsChanged();
}

bool WorkspaceCommands::executeCommand(const QString &id)
{
    if (id == QStringLiteral("layout.sidebar")) {
        m_controller.setRailVisible(!m_controller.railVisible());
        return true;
    }
    if (id == QStringLiteral("layout.ai")) {
        m_controller.setAiVisible(!m_controller.aiVisible());
        return true;
    }
    if (id == QStringLiteral("action.newProject")) {
        m_controller.createProject();
        m_controller.setModule(QStringLiteral("project"));
        return true;
    }
    if (id.startsWith(QStringLiteral("nav."))) {
        const QString module = id.mid(4);
        if (module == QStringLiteral("project") || module == QStringLiteral("setting")
            || module == QStringLiteral("outline") || module == QStringLiteral("chapter")
            || module == QStringLiteral("review") || module == QStringLiteral("ideas")) {
            m_controller.setModule(module);
            return true;
        }
    }
    return false;
}

void WorkspaceCommands::goBack()
{
    if (m_backStack.isEmpty())
        return;
    const AppController::Module module = m_backStack.takeLast();
    m_restoringHistory = true;
    m_controller.setCurrentModule(module);
    m_restoringHistory = false;
    emit historyChanged();
}

void WorkspaceCommands::revertFailedNavigation(AppController::Module shownModule)
{
    if (m_controller.currentModule() == shownModule)
        return;
    if (!m_backStack.isEmpty() && m_backStack.last() == shownModule) {
        m_backStack.removeLast();
        emit historyChanged();
    }
    m_restoringHistory = true;
    m_controller.setCurrentModule(shownModule);
    m_restoringHistory = false;
}
