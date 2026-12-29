#include "ChatService.h"
#include "AiDatabase.h"
#include "CredentialStore.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>
#include <QTimer>
#include <QUuid>

ChatService::ChatService(AiDatabase &database, QObject *parent)
    : QObject(parent), m_database(database), m_manager(new QNetworkAccessManager(this)) {}

QString ChatService::send(const QString &providerId, const QString &model,
                          const QVariantList &messages)
{
    QVariantMap provider;
    for (const QVariant &item : m_database.providers()) {
        const QVariantMap row = item.toMap();
        if (row.value(QStringLiteral("id")).toString() == providerId) { provider = row; break; }
    }
    const QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (provider.isEmpty()) {
        emit failed(requestId, QStringLiteral("provider_not_found"), QStringLiteral("AI 服务配置不存在"));
        return requestId;
    }
    QString credentialError;
    const QString key = CredentialStore().read(provider.value(QStringLiteral("keyRef")).toString(),
                                                &credentialError);
    if (!credentialError.isEmpty()) {
        emit failed(requestId, QStringLiteral("credential_error"), credentialError);
        return requestId;
    }
    QUrl url(provider.value(QStringLiteral("baseUrl")).toString());
    QString path = url.path();
    if (!path.endsWith(QLatin1Char('/'))) path += QLatin1Char('/');
    if (path.endsWith(QStringLiteral("chat/completions/"))) {
        path.chop(1);
    } else if (!path.endsWith(QStringLiteral("chat/"))) {
        path += QStringLiteral("chat/completions");
    }
    url.setPath(path);
    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    if (!key.isEmpty()) request.setRawHeader("Authorization", "Bearer " + key.toUtf8());
    QJsonObject body;
    body.insert(QStringLiteral("model"), model.isEmpty()
        ? provider.value(QStringLiteral("selectedModel")).toString() : model);
    body.insert(QStringLiteral("stream"), true);
    body.insert(QStringLiteral("messages"), QJsonArray::fromVariantList(messages));
    QNetworkReply *reply = m_manager->post(request, QJsonDocument(body).toJson(QJsonDocument::Compact));
    m_replies.insert(requestId, reply);
    const int timeoutMs = provider.value(QStringLiteral("timeoutMs"), 60000).toInt();
    QTimer::singleShot(qMax(1000, timeoutMs), reply, [reply] {
        if (!reply->isFinished()) reply->abort();
    });
    connect(reply, &QNetworkReply::readyRead, this, [this, requestId, reply] {
        QString &buffer = m_buffers[requestId];
        buffer += QString::fromUtf8(reply->readAll());
        while (true) {
            const int end = buffer.indexOf('\n');
            if (end < 0) break;
            QString line = buffer.left(end).trimmed();
            buffer.remove(0, end + 1);
            if (!line.startsWith(QStringLiteral("data:"))) continue;
            const QString data = line.mid(5).trimmed();
            if (data == QStringLiteral("[DONE]")) continue;
            QJsonParseError parseError;
            const QJsonDocument doc = QJsonDocument::fromJson(data.toUtf8(), &parseError);
            if (parseError.error != QJsonParseError::NoError || !doc.isObject()) continue;
            const QJsonArray choices = doc.object().value(QStringLiteral("choices")).toArray();
            if (choices.isEmpty()) continue;
            const QString delta = choices.first().toObject().value(QStringLiteral("delta"))
                                      .toObject().value(QStringLiteral("content")).toString();
            if (!delta.isEmpty()) { m_texts[requestId] += delta; emit chunk(requestId, delta); }
        }
    });
    connect(reply, &QNetworkReply::finished, this, [this, requestId, reply] { finishReply(requestId, reply); });
    emit busyChanged();
    return requestId;
}

void ChatService::cancel(const QString &requestId)
{
    if (auto *reply = m_replies.value(requestId)) reply->abort();
}

void ChatService::finishReply(const QString &requestId, QNetworkReply *reply)
{
    const QString text = m_texts.take(requestId);
    m_buffers.remove(requestId);
    m_replies.remove(requestId);
    if (reply->error() != QNetworkReply::NoError) {
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QString code = reply->error() == QNetworkReply::OperationCanceledError
            ? QStringLiteral("canceled") : (status == 401 ? QStringLiteral("auth_failed")
            : status == 429 ? QStringLiteral("rate_limited") : QStringLiteral("network_error"));
        emit failed(requestId, code, reply->errorString());
    } else {
        emit finished(requestId, text);
    }
    reply->deleteLater();
    emit busyChanged();
}

