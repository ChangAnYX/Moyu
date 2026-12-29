#pragma once

#include <QObject>
#include <QHash>
#include <QString>
#include <QVariantList>

class QNetworkAccessManager;
class QNetworkReply;
class AiDatabase;

class ChatService final : public QObject
{
    Q_OBJECT
public:
    explicit ChatService(AiDatabase &database, QObject *parent = nullptr);
    QString send(const QString &providerId, const QString &model, const QVariantList &messages);
    void cancel(const QString &requestId);
    bool busy() const { return !m_replies.isEmpty(); }
signals:
    void chunk(const QString &requestId, const QString &text);
    void finished(const QString &requestId, const QString &text);
    void failed(const QString &requestId, const QString &code, const QString &message);
    void busyChanged();
private:
    void finishReply(const QString &requestId, QNetworkReply *reply);
    AiDatabase &m_database;
    QNetworkAccessManager *m_manager;
    QHash<QString, QNetworkReply *> m_replies;
    QHash<QString, QString> m_buffers;
    QHash<QString, QString> m_texts;
};

