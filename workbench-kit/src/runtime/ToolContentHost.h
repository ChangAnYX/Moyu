#pragma once
#include <QObject>
#include <QPointer>
#include <QQuickItem>
class ToolRegistry;

// ???????????????????????????
class ToolContentHost : public QObject {
    Q_OBJECT
public:
    ToolContentHost(ToolRegistry *registry, QObject *parent = nullptr);
    ~ToolContentHost() override;
    QObject *attachView(const QString &id, QQuickItem *host);
    QObject *contentItem(const QString &id) const;
    void releaseContents();
public slots:
    void parkContents();
signals:
    void contentError(const QString &viewId, const QString &message);
private:
    struct Entry { QPointer<QQuickItem> item; QMetaObject::Connection width, height; };
    ToolRegistry *m_registry;
    QMap<QString, Entry> m_contents;
};
