#pragma once

#include "controller/base/IController.h"
#include <QVariantList>

class ApplicationRuntime;
class ChatService;
class ChatController final : public IController
{
    Q_OBJECT
    Q_PROPERTY(QVariantList providers READ providers NOTIFY providersChanged)
    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
public:
    explicit ChatController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    QVariantList providers() const;
    bool available() const;
    QString error() const;
    bool busy() const;
    Q_INVOKABLE QString sendMessage(const QString &providerId, const QString &model,
                                    const QVariantList &messages);
    Q_INVOKABLE void cancelRequest(const QString &requestId);
    Q_INVOKABLE QVariantMap saveProvider(const QVariantMap &provider);
    Q_INVOKABLE QVariantMap removeProvider(const QString &id);
    Q_INVOKABLE QVariantMap setDefaultProvider(const QString &id);
    Q_INVOKABLE QVariantList sessions(const QString &projectId) const;
    Q_INVOKABLE QVariantMap saveSession(const QVariantMap &session);
    Q_INVOKABLE QVariantMap archiveSession(const QString &id, bool archived = true);
    Q_INVOKABLE QVariantMap removeSession(const QString &id);
    Q_INVOKABLE QVariantMap readTranscript(const QString &relativePath) const;
    Q_INVOKABLE QVariantMap saveTranscript(const QString &relativePath, const QVariantMap &payload);
signals:
    void providersChanged();
    void sessionsChanged(const QString &projectId);
    void errorChanged();
    void busyChanged();
    void assistantChunk(const QString &requestId, const QString &text);
    void assistantFinished(const QString &requestId, const QString &text);
    void requestFailed(const QString &requestId, const QString &code, const QString &message);
private:
    void setError(const QString &error);
    QString m_error;
    ChatService *m_chatService = nullptr;
};
