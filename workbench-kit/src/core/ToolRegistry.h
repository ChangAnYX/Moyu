#pragma once
#include <QObject>
#include <QVariantMap>
#include <QPointer>
#include <QQmlComponent>

// ???????????????????????????
class ToolRegistry : public QObject {
    Q_OBJECT
public:
    explicit ToolRegistry(QObject *parent = nullptr) : QObject(parent) {}
    bool registerTool(const QVariantMap &definition, QQmlComponent *component);
    bool contains(const QString &id) const { return m_entries.contains(id); }
    QStringList ids() const { return m_order; }
    QVariantMap tool(const QString &id) const { return m_entries.value(id).definition; }
    QQmlComponent *component(const QString &id) const { return m_entries.value(id).component; }
    QVariantList tools() const;
signals:
    void changed();
    void error(const QString &message);
private:
    struct Entry { QVariantMap definition; QPointer<QQmlComponent> component; };
    QMap<QString, Entry> m_entries;
    QStringList m_order;
};
