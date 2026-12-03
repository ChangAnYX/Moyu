#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QTimer>
#include <QtQmlIntegration/qqmlintegration.h>
#include <QtQml/qqml.h>

class QQmlEngine;
class QJSEngine;
class QQuickWindow;

class FpsMonitor final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int fps READ fps NOTIFY fpsChanged)
public:
    explicit FpsMonitor(QObject *parent = nullptr);

    int fps() const { return m_fps; }
    void attachWindow(QQuickWindow *window);

signals:
    void fpsChanged();

private:
    void sample();
    void setFps(int fps);

    QElapsedTimer m_elapsed;
    QTimer m_sampleTimer;
    int m_frameCount = 0;
    int m_fps = 0;
    bool m_attached = false;
};

struct FpsMonitorQml
{
    Q_GADGET
    QML_FOREIGN(FpsMonitor)
    QML_NAMED_ELEMENT(FpsMonitor)
    QML_SINGLETON
public:
    static FpsMonitor *instance;
    static FpsMonitor *create(QQmlEngine *engine, QJSEngine *scriptEngine);
};
