#pragma once

#include <QDebug>
#include <QElapsedTimer>
#include <QStringList>
#include <QtGlobal>

// Opt-in timing for separating synchronous C++ work from UI frame timings.
class PerfTrace final {
public:
    explicit PerfTrace(const char *operation, const QString &detail = {})
        : m_operation(QString::fromLatin1(operation)), m_detail(detail),
          m_enabled(qEnvironmentVariableIsSet("MOYU_PERF_TRACE"))
    {
        if (m_enabled) m_timer.start();
    }

    ~PerfTrace()
    {
        if (!m_enabled) return;
        qInfo().noquote() << QStringLiteral("PERF_CPP operation=%1 detail=%2 totalMs=%3 %4")
                                 .arg(m_operation, m_detail)
                                 .arg(m_timer.nsecsElapsed() / 1000000.0, 0, 'f', 3)
                                 .arg(m_laps.join(' '));
    }

    void lap(const char *phase)
    {
        if (!m_enabled) return;
        const qint64 elapsed = m_timer.nsecsElapsed();
        m_laps.append(QStringLiteral("%1Ms=%2")
                          .arg(QString::fromLatin1(phase))
                          .arg((elapsed - m_previousNs) / 1000000.0, 0, 'f', 3));
        m_previousNs = elapsed;
    }

private:
    QString m_operation;
    QString m_detail;
    bool m_enabled = false;
    QElapsedTimer m_timer;
    qint64 m_previousNs = 0;
    QStringList m_laps;
};
