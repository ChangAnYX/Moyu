#pragma once
#include <QObject>
#include <QPointer>
#include <QQuickWindow>
class HostWindowRegistry : public QObject {
    Q_OBJECT
public:
    explicit HostWindowRegistry(QObject *parent = nullptr) : QObject(parent) {}
    void registerWindow(const QString &id, QQuickWindow *window) { m_windows[id] = window; }
    bool containsPoint(const QPoint &point) const;
    QVariantMap constrainSnapshot(QVariantMap snapshot) const;
private:
    QMap<QString, QPointer<QQuickWindow>> m_windows;
};
