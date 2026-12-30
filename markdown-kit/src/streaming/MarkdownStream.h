#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QtQmlIntegration/qqmlintegration.h>
#include <QQmlEngine>

class MarkdownStream : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString markdown READ markdown NOTIFY markdownChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)

    Q_PROPERTY(QVariantList rules READ rules WRITE setRules NOTIFY rulesChanged)
    Q_PROPERTY(QString pendingText READ pendingText NOTIFY markdownChanged)
    Q_PROPERTY(int stableLength READ stableLength NOTIFY markdownChanged)
    Q_PROPERTY(QVariantList nodes READ nodes NOTIFY markdownChanged)
public:
    QVariantList rules() const { return m_rules; }
    void setRules(const QVariantList &rules);
    QString pendingText() const { return m_markdown.mid(m_stable); }
    int stableLength() const { return m_stable; }
    QVariantList nodes() const { return m_nodes; }
    explicit MarkdownStream(QObject *parent = nullptr);

    QString markdown() const { return m_markdown; }
    bool running() const { return m_running; }

    Q_INVOKABLE QString begin();
    Q_INVOKABLE bool append(const QString &token, const QString &chunk);
    Q_INVOKABLE bool finish(const QString &token);
    Q_INVOKABLE bool cancel(const QString &token);

signals:
    void rulesChanged();
    void regionReady(const QString &region);
    void regionsReset();
    void markdownChanged();
    void runningChanged();
    void streamFinished(const QString &token);
    void streamCancelled(const QString &token);

private slots:
    void flushPending();

private:
    void setRunning(bool running);
    void scan();
    void resetRegions();
    QVariantList m_rules, m_nodes;
    QString m_fence;
    QStringList m_containers;
    int m_line=0, m_probe=0, m_stable=0;
    QString m_markdown;
    QString m_pending;
    QString m_token;
    QTimer m_flushTimer;
    bool m_running = false;
};
