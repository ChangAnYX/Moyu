#pragma once
#include <QObject>
#include <QJsonObject>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>
#include <QQmlComponent>
#include <QtQml/qqmlregistration.h>
#include <functional>
class ToolRegistry;
class DockLayout;
class ToolContentHost;
class HostWindowRegistry;
class ToolDragSession;
class LayoutPersistence;

class WorkbenchController : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantMap layout READ layout NOTIFY layoutChanged)
    Q_PROPERTY(int stateRevision READ stateRevision NOTIFY stateChanged)
    Q_PROPERTY(QStringList floatingIds READ floatingIds NOTIFY floatingIdsChanged)
    Q_PROPERTY(QVariantList tools READ tools NOTIFY registryChanged)
    Q_PROPERTY(QString storagePath READ storagePath WRITE setStoragePath NOTIFY storagePathChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)
    Q_PROPERTY(bool dragging READ dragging NOTIFY draggingChanged)
public:
    explicit WorkbenchController(QObject *parent = nullptr);
    ~WorkbenchController() override;
    QVariantMap layout() const;
    int stateRevision() const;
    QStringList floatingIds() const;
    QVariantList tools() const;
    QString storagePath() const;
    void setStoragePath(const QString &path);
    QString lastError() const { return m_lastError; }
    bool dragging() const;

    Q_INVOKABLE bool registerTool(const QVariantMap &definition, QQmlComponent *content = nullptr);
    Q_INVOKABLE void initialize();
    Q_INVOKABLE void resetLayout();
    Q_INVOKABLE QVariantMap rootNode(const QString &area, const QString &host = "main") const;
    Q_INVOKABLE QVariantMap tool(const QString &id) const;
    Q_INVOKABLE QVariantMap group(const QString &id) const;
    Q_INVOKABLE QVariantList slotGroups(const QString &slotId) const;
    Q_INVOKABLE QString activeGroup(const QString &slotId) const;
    Q_INVOKABLE QStringList visibleViews(const QString &groupId) const;
    Q_INVOKABLE QString groupForTool(const QString &id) const;
    Q_INVOKABLE QString slotForGroup(const QString &groupId) const;
    Q_INVOKABLE QString hostForGroup(const QString &groupId) const;
    Q_INVOKABLE QString areaForGroup(const QString &groupId) const;
    Q_INVOKABLE bool activateGroup(const QString &slotId, const QString &groupId);
    Q_INVOKABLE bool openTool(const QString &id);
    Q_INVOKABLE bool hideTool(const QString &id);
    Q_INVOKABLE bool hideGroup(const QString &id);
    Q_INVOKABLE bool hideHost(const QString &hostId);
    Q_INVOKABLE bool isHidden(const QString &id) const;
    Q_INVOKABLE bool isCollapsed(const QString &id) const;
    Q_INVOKABLE void setCollapsed(const QString &id, bool collapsed);
    Q_INVOKABLE bool moveTool(const QString &id, const QString &targetGroup, int index = -1);
    Q_INVOKABLE bool moveGroup(const QString &id, const QString &targetSlot, int index = -1);
    Q_INVOKABLE bool mergeGroup(const QString &id, const QString &targetGroup);
    Q_INVOKABLE bool moveToArea(const QString &kind, const QString &id, const QString &area);
    Q_INVOKABLE bool split(const QString &kind, const QString &id, const QString &targetSlot, const QString &edge);
    Q_INVOKABLE bool floatItem(const QString &kind, const QString &id, int x = -1, int y = -1);
    Q_INVOKABLE bool dockGroup(const QString &groupId);
    Q_INVOKABLE bool renameGroup(const QString &groupId, const QString &title);
    Q_INVOKABLE void toggleMaximized(const QString &groupId);
    Q_INVOKABLE QString maximized(const QString &host = "main") const;
    Q_INVOKABLE void setMetric(const QString &key, const QVariant &value);
    Q_INVOKABLE QVariant metric(const QString &key, const QVariant &fallback = {}) const;
    Q_INVOKABLE void setRatio(const QString &nodeId, double value);
    Q_INVOKABLE double ratio(const QString &nodeId) const;
    Q_INVOKABLE void setViewWeight(const QString &id, double weight);
    Q_INVOKABLE double viewWeight(const QString &id) const;
    Q_INVOKABLE QVariantMap hostInfo(const QString &hostId) const;
    Q_INVOKABLE bool hostVisible(const QString &hostId) const;
    Q_INVOKABLE void setHostGeometry(const QString &hostId, int x, int y, int width, int height);
    Q_INVOKABLE void registerWindow(const QString &hostId, QQuickWindow *window);
    Q_INVOKABLE QObject *attachView(const QString &id, QQuickItem *host);
    Q_INVOKABLE QObject *contentItem(const QString &id) const;
    Q_INVOKABLE void releaseContents();
    Q_INVOKABLE void triggerAction(const QString &viewId, const QString &actionId);
    Q_INVOKABLE bool startDrag(QQuickItem *source, const QString &kind, const QString &id);
    Q_INVOKABLE bool dropPayload(const QString &payload, const QString &slotId, const QString &mode, int index = -1);
    Q_INVOKABLE QVariantMap snapshot() const;
    Q_INVOKABLE bool restore(const QVariantMap &snapshot);
    Q_INVOKABLE bool save(const QString &path = {});
    Q_INVOKABLE bool load(const QString &path = {});
    Q_INVOKABLE QStringList validate() const;

signals:
    void layoutChanged();
    void stateChanged();
    void floatingIdsChanged();
    void registryChanged();
    void storagePathChanged();
    void errorChanged();
    void draggingChanged();
    void actionTriggered(const QString &viewId, const QString &actionId);
    void operationCommitted(const QString &operation);
    void contentError(const QString &viewId, const QString &message);

private:
    ToolRegistry *m_registry;
    DockLayout *m_dock;
    ToolContentHost *m_content;
    HostWindowRegistry *m_windows;
    ToolDragSession *m_drag;
    LayoutPersistence *m_persistence;
    QString m_lastError;
    void reportError(const QString &message);
};
