#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QQmlEngine>

class MarkdownStream : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString markdown READ markdown NOTIFY markdownChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)

public:
    explicit MarkdownStream(QObject *parent = nullptr);

    QString markdown() const { return m_markdown; }
    bool running() const { return m_running; }

    Q_INVOKABLE QString begin();
    Q_INVOKABLE bool append(const QString &token, const QString &chunk);
    Q_INVOKABLE bool finish(const QString &token);
    Q_INVOKABLE bool cancel(const QString &token);

signals:
    void markdownChanged();
    void runningChanged();
    void streamFinished(const QString &token);
    void streamCancelled(const QString &token);

private slots:
    void flushPending();

private:
    void setRunning(bool running);
    QString m_markdown;
    QString m_pending;
    QString m_token;
    QTimer m_flushTimer;
    bool m_running = false;
};
