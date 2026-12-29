#include "ChatController.h"
#include "runtime/ApplicationRuntime.h"
#include "service/ai/CredentialStore.h"
#include "service/ai/ChatService.h"
#include <QUuid>

ChatController::ChatController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent)
{
    m_chatService = new ChatService(runtime.aiDatabase(), this);
    connect(m_chatService, &ChatService::busyChanged, this, &ChatController::busyChanged);
    connect(m_chatService, &ChatService::chunk, this, &ChatController::assistantChunk);
    connect(m_chatService, &ChatService::finished, this, &ChatController::assistantFinished);
    connect(m_chatService, &ChatService::failed, this, &ChatController::requestFailed);
    connect(&runtime.aiDatabase(), &AiDatabase::changed, this,
            &ChatController::providersChanged);
}

bool ChatController::busy() const { return m_chatService && m_chatService->busy(); }
QString ChatController::sendMessage(const QString &providerId, const QString &model,
                                    const QVariantList &messages)
{
    return m_chatService ? m_chatService->send(providerId, model, messages) : QString{};
}
void ChatController::cancelRequest(const QString &requestId)
{
    if (m_chatService) m_chatService->cancel(requestId);
}

QVariantList ChatController::providers() const { return m_runtime.aiDatabase().providers(); }
bool ChatController::available() const { return m_runtime.aiDatabase().isOpen(); }
QString ChatController::error() const
{
    return m_error.isEmpty() ? m_runtime.aiDatabase().error() : m_error;
}
void ChatController::setError(const QString &error)
{
    if (m_error == error) return;
    m_error = error;
    emit errorChanged();
}

QVariantMap ChatController::saveProvider(const QVariantMap &provider)
{
    QVariantMap input = provider;
    const QString secret = provider.value(QStringLiteral("keySecret")).toString();
    if (!secret.isEmpty()) {
        const QString keyRef = provider.value(QStringLiteral("keyRef")).toString().isEmpty()
            ? QStringLiteral("Moyu/AI/%1").arg(QUuid::createUuid().toString(QUuid::WithoutBraces))
            : provider.value(QStringLiteral("keyRef")).toString();
        CredentialStore store;
        QString credentialError;
        if (!store.save(keyRef, secret, &credentialError)) {
            setError(credentialError);
            return reply(ResponseCode::StorageError, {}, error());
        }
        input.insert(QStringLiteral("keyRef"), keyRef);
    }
    QVariantMap saved;
    if (!m_runtime.aiDatabase().saveProvider(input, &saved)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    return reply(ResponseCode::Ok, saved);
}
QVariantMap ChatController::removeProvider(const QString &id)
{
    QString keyRef;
    for (const QVariant &item : providers()) {
        const QVariantMap row = item.toMap();
        if (row.value(QStringLiteral("id")).toString() == id) {
            keyRef = row.value(QStringLiteral("keyRef")).toString();
            break;
        }
    }
    if (!m_runtime.aiDatabase().removeProvider(id)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    if (!keyRef.isEmpty()) CredentialStore().remove(keyRef);
    setError({});
    return reply(ResponseCode::Ok);
}
QVariantMap ChatController::setDefaultProvider(const QString &id)
{
    if (!m_runtime.aiDatabase().setDefaultProvider(id)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    return reply(ResponseCode::Ok);
}
QVariantList ChatController::sessions(const QString &projectId) const
{
    return m_runtime.aiDatabase().sessions(projectId);
}
QVariantMap ChatController::saveSession(const QVariantMap &session)
{
    QVariantMap saved;
    if (!m_runtime.aiDatabase().saveSession(session, &saved)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    emit sessionsChanged(session.value(QStringLiteral("projectId")).toString());
    return reply(ResponseCode::Ok, saved);
}
QVariantMap ChatController::archiveSession(const QString &id, bool archived)
{
    if (!m_runtime.aiDatabase().archiveSession(id, archived)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    return reply(ResponseCode::Ok);
}
QVariantMap ChatController::removeSession(const QString &id)
{
    QString transcriptPath;
    if (!m_runtime.aiDatabase().removeSession(id, &transcriptPath)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    if (!transcriptPath.isEmpty() && !m_runtime.aiDatabase().removeTranscript(transcriptPath)) {
        setError(QStringLiteral("会话索引已删除，但正文文件删除失败"));
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    return reply(ResponseCode::Ok);
}
QVariantMap ChatController::readTranscript(const QString &relativePath) const
{
    return reply(ResponseCode::Ok, m_runtime.aiDatabase().readTranscript(relativePath));
}
QVariantMap ChatController::saveTranscript(const QString &relativePath,
                                           const QVariantMap &payload)
{
    if (!m_runtime.aiDatabase().writeTranscript(relativePath, payload)) {
        setError(m_runtime.aiDatabase().error());
        return reply(ResponseCode::StorageError, {}, error());
    }
    setError({});
    return reply(ResponseCode::Ok);
}
