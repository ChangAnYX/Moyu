#pragma once
#include <QObject>
#include <QQuickItem>
class DockLayout;
class HostWindowRegistry;
class ToolDragSession : public QObject {
    Q_OBJECT
public:
    ToolDragSession(DockLayout *layout, HostWindowRegistry *windows, QObject *parent = nullptr);
    bool dragging() const { return m_dragging; }
    bool startDrag(QQuickItem *source, const QString &kind, const QString &id);
    bool dropPayload(const QString &payload, const QString &slot, const QString &mode, int index);
signals:
    void draggingChanged();
protected:
    bool eventFilter(QObject *object, QEvent *event) override;
private:
    DockLayout *m_layout;
    HostWindowRegistry *m_windows;
    bool m_dragging = false, m_cancelled = false;
    QString m_token;
};
