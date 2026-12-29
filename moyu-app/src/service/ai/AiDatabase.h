#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

class QSqlDatabase;

class AiDatabase final : public QObject
{
    Q_OBJECT
public:
    explicit AiDatabase(const QString &databasePath = {}, QObject *parent = nullptr);
    ~AiDatabase() override;

    bool isOpen() const noexcept { return m_open; }
    QString error() const { return m_error; }
    QString databasePath() const { return m_databasePath; }
    QString dataDirectory() const { return m_dataDirectory; }

    QVariantList providers() const;
    bool saveProvider(QVariantMap provider, QVariantMap *saved = nullptr);
    bool removeProvider(const QString &id);
    bool setDefaultProvider(const QString &id);

    QVariantList sessions(const QString &projectId) const;
    bool saveSession(const QVariantMap &session, QVariantMap *saved = nullptr);
    bool archiveSession(const QString &id, bool archived);
    bool removeSession(const QString &id, QString *transcriptPath = nullptr);

    bool writeTranscript(const QString &relativePath, const QVariantMap &payload);
    QVariantMap readTranscript(const QString &relativePath) const;
    bool removeTranscript(const QString &relativePath);

signals:
    void changed();

private:
    bool open();
    bool initializeSchema();
    bool execute(const QString &sql, const QVariantList &bindings = {});
    void setError(const QString &error) const;
    QString resolveTranscriptPath(const QString &relativePath) const;

    QString m_databasePath;
    QString m_dataDirectory;
    QString m_connectionName;
    mutable QString m_error;
    bool m_open = false;
    QSqlDatabase *m_database = nullptr;
};

