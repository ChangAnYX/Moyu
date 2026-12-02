#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVector>
#include <QtQmlIntegration/qqmlintegration.h>
#include <QtQml/qqml.h>
#include "appcontroller.h"

class QQmlEngine;
class QJSEngine;

// Small, synchronous navigation state. Page creation remains asynchronous in AppLayout.
class WorkspaceCommands final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList results READ results NOTIFY resultsChanged)
    Q_PROPERTY(bool canGoBack READ canGoBack NOTIFY historyChanged)
public:
    explicit WorkspaceCommands(AppController &controller, QObject *parent = nullptr);

    QVariantList results() const { return m_results; }
    bool canGoBack() const { return !m_backStack.isEmpty(); }

    Q_INVOKABLE void setQuery(const QString &query);
    Q_INVOKABLE bool executeCommand(const QString &id);
    Q_INVOKABLE void goBack();
    Q_INVOKABLE void revertFailedNavigation(AppController::Module shownModule);

signals:
    void resultsChanged();
    void historyChanged();

private:
    void recordModuleChange();

    AppController &m_controller;
    AppController::Module m_lastModule;
    QString m_query;
    QVector<AppController::Module> m_backStack;
    QVariantList m_results;
    bool m_restoringHistory = false;
};

struct WorkspaceCommandsQml
{
    Q_GADGET
    QML_FOREIGN(WorkspaceCommands)
    QML_NAMED_ELEMENT(WorkspaceCommands)
    QML_SINGLETON
public:
    static WorkspaceCommands *instance;
    static WorkspaceCommands *create(QQmlEngine *engine, QJSEngine *scriptEngine);
};
