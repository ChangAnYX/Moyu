#include "fpsmonitor.h"

#include <QQmlEngine>
#include <QQuickWindow>
#include <QtMath>

FpsMonitor::FpsMonitor(QObject *parent) : QObject(parent)
{
    m_sampleTimer.setInterval(1000);
    connect(&m_sampleTimer, &QTimer::timeout, this, &FpsMonitor::sample);
}

void FpsMonitor::attachWindow(QQuickWindow *window)
{
    if (!window || m_attached) return;
    m_attached = true;
    m_elapsed.start();
    connect(window, &QQuickWindow::frameSwapped, this,
            [this] { ++m_frameCount; }, Qt::QueuedConnection);
    connect(window, &QObject::destroyed, this, [this] {
        m_sampleTimer.stop();
        m_attached = false;
        m_frameCount = 0;
        setFps(0);
    });
    m_sampleTimer.start();
}

void FpsMonitor::sample()
{
    const qint64 elapsedMs = m_elapsed.restart();
    const int nextFps = m_frameCount < 2
        ? 0 : qRound(1000.0 * m_frameCount / qMax<qint64>(elapsedMs, 1));
    m_frameCount = 0;
    setFps(nextFps);
}

void FpsMonitor::setFps(int fps)
{
    if (m_fps == fps) return;
    m_fps = fps;
    emit fpsChanged();
}
