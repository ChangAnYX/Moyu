#pragma once
#include <QObject>
#include <QJsonObject>
#include <QVariantMap>
class ToolRegistry;
class DockLayout : public QObject {
    Q_OBJECT
public:
    explicit DockLayout(ToolRegistry *registry, QObject *parent = nullptr);
    QVariantMap layout() const { return m_layout.toVariantMap(); }
    int stateRevision() const { return m_stateRevision; }
    bool initialized() const { return m_initialized; }
    QString lastError() const { return m_lastError; }
    QStringList floatingIds() const;
    QVariantMap tool(const QString &id) const;
    void initialize();
    void resetLayout();
    QVariantMap rootNode(const QString &area, const QString &host = "main") const;
    QVariantMap group(const QString &id) const;
    QVariantList slotGroups(const QString &slotId) const;
    QString activeGroup(const QString &slotId) const;
    QStringList visibleViews(const QString &groupId) const;
    QString groupForTool(const QString &id) const;
    QString slotForGroup(const QString &groupId) const;
    QString hostForGroup(const QString &groupId) const;
    QString areaForGroup(const QString &groupId) const;
    bool activateGroup(const QString &slotId, const QString &groupId);
    bool openTool(const QString &id);
    bool hideTool(const QString &id);
    bool hideGroup(const QString &id);
    bool hideHost(const QString &hostId);
    bool isHidden(const QString &id) const;
    bool isCollapsed(const QString &id) const;
    void setCollapsed(const QString &id, bool collapsed);
    bool moveTool(const QString &id, const QString &targetGroup, int index = -1);
    bool moveGroup(const QString &id, const QString &targetSlot, int index = -1);
    bool mergeGroup(const QString &id, const QString &targetGroup);
    bool moveToArea(const QString &kind, const QString &id, const QString &area);
    bool split(const QString &kind, const QString &id, const QString &targetSlot, const QString &edge);
    bool floatItem(const QString &kind, const QString &id, int x = -1, int y = -1);
    bool dockGroup(const QString &groupId);
    bool renameGroup(const QString &groupId, const QString &title);
    void toggleMaximized(const QString &groupId);
    QString maximized(const QString &host = "main") const;
    void setMetric(const QString &key, const QVariant &value);
    QVariant metric(const QString &key, const QVariant &fallback = {}) const;
    void setRatio(const QString &nodeId, double value);
    double ratio(const QString &nodeId) const;
    void setViewWeight(const QString &id, double weight);
    double viewWeight(const QString &id) const;
    QVariantMap hostInfo(const QString &hostId) const;
    bool hostVisible(const QString &hostId) const;
    void setHostGeometry(const QString &hostId, int x, int y, int width, int height);
    QVariantMap snapshot() const;
    bool restore(const QVariantMap &snapshot);
    QStringList validate() const;
signals:
    void aboutToChange();
    void layoutChanged();
    void stateChanged();
    void floatingIdsChanged();
    void errorChanged();
    void operationCommitted(const QString &operation);
private:
    ToolRegistry *m_registry;
    QJsonObject m_layout, m_defaults, m_state;
    QString m_lastError;
    int m_stateRevision = 0;
    bool m_initialized = false;
    bool fail(const QString &message);
    void changed();
    bool commit(QJsonObject next, const QString &operation);
    QString extractGroup(QJsonObject &layout, const QString &kind, const QString &id);
    QString defaultArea(const QJsonObject &layout, const QString &groupId) const;
    void rememberDock(QJsonObject &layout, const QString &groupId);
};
