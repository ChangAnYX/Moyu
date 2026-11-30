#include "windowframe.h"

#include <QQuickItem>
#include <QQuickWindow>
#include <QWKQuick/quickwindowagent.h>
#include <QDebug>

bool installWindowFrame(QQuickWindow *window)
{
    if (!window)
        return false;

    const auto item = [window](const char *name) {
        return window->findChild<QQuickItem *>(QString::fromLatin1(name));
    };
    QQuickItem *titleBar = item("windowTitleBar");
    QQuickItem *minimize = item("windowMinimizeButton");
    QQuickItem *maximize = item("windowMaximizeButton");
    QQuickItem *close = item("windowCloseButton");
    if (!titleBar || !minimize || !maximize || !close) {
        qWarning() << "Frameless window setup: missing title bar or caption buttons";
        return false;
    }

    auto *agent = new QWK::QuickWindowAgent(window);
    if (!agent->setup(window)) {
        qWarning() << "Frameless window setup: QWindowKit rejected the window";
        delete agent;
        return false;
    }
    agent->setTitleBar(titleBar);
    agent->setSystemButton(QWK::WindowAgentBase::Minimize, minimize);
    agent->setSystemButton(QWK::WindowAgentBase::Maximize, maximize);
    agent->setSystemButton(QWK::WindowAgentBase::Close, close);
    for (const char *name : {"titleFileMenu", "titleGoMenu", "titleViewMenu",
                             "titleBackButton", "titleCommandField",
                             "toggleAi"}) {
        if (QQuickItem *control = item(name))
            agent->setHitTestVisible(control);
        else
            qWarning() << "Frameless window setup: missing interactive item" << name;
    }
#ifdef Q_OS_WIN
    agent->setWindowAttribute(QStringLiteral("dark-mode"), true);
#endif
    return true;
}
