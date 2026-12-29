#include "AiDatabase.h"

#include <QDir>
#include <QDateTime>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QUuid>

namespace {
QVariantMap providerMap(QSqlQuery &query)
{
    return {
        {QStringLiteral("id"), query.value(QStringLiteral("id"))},
        {QStringLiteral("vendorName"), query.value(QStringLiteral("vendor_name"))},
        {QStringLiteral("adapterType"), query.value(QStringLiteral("adapter_type"))},
        {QStringLiteral("baseUrl"), query.value(QStringLiteral("base_url"))},
        {QStringLiteral("keyRef"), query.value(QStringLiteral("key_ref"))},
        {QStringLiteral("keyPresent"), !query.value(QStringLiteral("key_ref")).toString().isEmpty()},
        {QStringLiteral("selectedModel"), query.value(QStringLiteral("selected_model"))},
        {QStringLiteral("timeoutMs"), query.value(QStringLiteral("timeout_ms"))},
        {QStringLiteral("isEnabled"), query.value(QStringLiteral("is_enabled")).toInt() != 0},
        {QStringLiteral("isDefault"), query.value(QStringLiteral("is_default")).toInt() != 0},
        {QStringLiteral("createdAtMs"), query.value(QStringLiteral("created_at_ms"))},
        {QStringLiteral("updatedAtMs"), query.value(QStringLiteral("updated_at_ms"))}
    };
}

QVariantMap sessionMap(QSqlQuery &query)
{
    return {
        {QStringLiteral("id"), query.value(QStringLiteral("id"))},
        {QStringLiteral("projectId"), query.value(QStringLiteral("project_id"))},
        {QStringLiteral("title"), query.value(QStringLiteral("title"))},
        {QStringLiteral("providerId"), query.value(QStringLiteral("provider_id"))},
        {QStringLiteral("modelName"), query.value(QStringLiteral("model_name"))},
        {QStringLiteral("transcriptPath"), query.value(QStringLiteral("transcript_path"))},
        {QStringLiteral("messageCount"), query.value(QStringLiteral("message_count"))},
        {QStringLiteral("lastMessageAtMs"), query.value(QStringLiteral("last_message_at_ms"))},
        {QStringLiteral("status"), query.value(QStringLiteral("status"))},
        {QStringLiteral("parentSessionId"), query.value(QStringLiteral("parent_session_id"))},
        {QStringLiteral("createdAtMs"), query.value(QStringLiteral("created_at_ms"))},
        {QStringLiteral("updatedAtMs"), query.value(QStringLiteral("updated_at_ms"))}
    };
}
}

AiDatabase::AiDatabase(const QString &databasePath, QObject *parent)
    : QObject(parent)
{
    const QString appDir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    m_databasePath = databasePath.isEmpty() ? QDir(appDir).filePath(QStringLiteral("ai.sqlite"))
                                            : databasePath;
    m_dataDirectory = QDir(appDir).filePath(QStringLiteral("ai-data"));
    open();
}

AiDatabase::~AiDatabase()
{
    if (!m_database) return;
    m_database->close();
    delete m_database;
    QSqlDatabase::removeDatabase(m_connectionName);
}

void AiDatabase::setError(const QString &error) const
{
    m_error = error;
}

bool AiDatabase::open()
{
    if (!QDir().mkpath(QFileInfo(m_databasePath).absolutePath())
        || !QDir().mkpath(m_dataDirectory)) {
        setError(QStringLiteral("无法创建 AI 数据目录"));
        return false;
    }
    m_connectionName = QStringLiteral("moyu-ai-%1")
                           .arg(QUuid::createUuid().toString(QUuid::WithoutBraces));
    m_database = new QSqlDatabase(QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"),
                                                              m_connectionName));
    m_database->setDatabaseName(m_databasePath);
    if (!m_database->open()) {
        setError(m_database->lastError().text());
        return false;
    }
    if (!execute(QStringLiteral("PRAGMA foreign_keys = ON"))
        || !execute(QStringLiteral("PRAGMA busy_timeout = 5000"))
        || !initializeSchema()) {
        m_database->close();
        return false;
    }
    m_open = true;
    return true;
}

bool AiDatabase::initializeSchema()
{
    QSqlQuery version(*m_database);
    if (!version.exec(QStringLiteral("PRAGMA user_version")) || !version.next()) {
        setError(version.lastError().text());
        return false;
    }
    const int current = version.value(0).toInt();
    if (current > 1) {
        setError(QStringLiteral("不支持的 AI 数据库版本：%1").arg(current));
        return false;
    }
    if (current == 1) return true;

    QFile schema(QStringLiteral(":/res/sql/001-ai-schema.sql"));
    if (!schema.open(QIODevice::ReadOnly)) {
        setError(QStringLiteral("无法读取内置 AI 数据库结构"));
        return false;
    }
    if (!execute(QStringLiteral("BEGIN"))) return false;
    const QStringList statements = QString::fromUtf8(schema.readAll()).split(';');
    for (const QString &statement : statements) {
        if (statement.trimmed().isEmpty()) continue;
        if (!execute(statement)) {
            execute(QStringLiteral("ROLLBACK"));
            return false;
        }
    }
    if (!execute(QStringLiteral("PRAGMA user_version = 1"))
        || !execute(QStringLiteral("COMMIT"))) {
        execute(QStringLiteral("ROLLBACK"));
        return false;
    }
    return true;
}

bool AiDatabase::execute(const QString &sql, const QVariantList &bindings)
{
    if (!m_database || !m_database->isOpen()) {
        setError(QStringLiteral("AI 数据库未打开"));
        return false;
    }
    QSqlQuery query(*m_database);
    if (!query.prepare(sql)) {
        setError(query.lastError().text());
        return false;
    }
    for (const QVariant &value : bindings) query.addBindValue(value);
    if (!query.exec()) {
        setError(query.lastError().text());
        return false;
    }
    return true;
}

QVariantList AiDatabase::providers() const
{
    QVariantList result;
    if (!m_database || !m_database->isOpen()) return result;
    QSqlQuery query(*m_database);
    if (!query.exec(QStringLiteral("SELECT * FROM ai_providers ORDER BY is_default DESC, vendor_name"))) {
        setError(query.lastError().text());
        return result;
    }
    while (query.next()) result.append(providerMap(query));
    return result;
}

bool AiDatabase::saveProvider(QVariantMap provider, QVariantMap *saved)
{
    if (!m_open) return false;
    const QString id = provider.value(QStringLiteral("id")).toString().isEmpty()
        ? QUuid::createUuid().toString(QUuid::WithoutBraces)
        : provider.value(QStringLiteral("id")).toString();
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    const qint64 created = provider.value(QStringLiteral("createdAtMs"), now).toLongLong();
    const bool isDefault = provider.value(QStringLiteral("isDefault"), false).toBool();
    if (isDefault && !execute(QStringLiteral("UPDATE ai_providers SET is_default = 0"))) return false;
    const QString sql = QStringLiteral(
        "INSERT INTO ai_providers "
        "(id,vendor_name,adapter_type,base_url,key_ref,selected_model,timeout_ms,is_enabled,is_default,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?,?,?,?,?) "
        "ON CONFLICT(id) DO UPDATE SET vendor_name=excluded.vendor_name,adapter_type=excluded.adapter_type,"
        "base_url=excluded.base_url,key_ref=excluded.key_ref,selected_model=excluded.selected_model,"
        "timeout_ms=excluded.timeout_ms,is_enabled=excluded.is_enabled,is_default=excluded.is_default,"
        "updated_at_ms=excluded.updated_at_ms");
    if (!execute(sql, {
        id,
        provider.value(QStringLiteral("vendorName")).toString(),
        provider.value(QStringLiteral("adapterType"), QStringLiteral("openai_compatible")).toString(),
        provider.value(QStringLiteral("baseUrl")).toString(),
        provider.value(QStringLiteral("keyRef")).toString(),
        provider.value(QStringLiteral("selectedModel")).toString(),
        provider.value(QStringLiteral("timeoutMs"), 60000).toInt(),
        provider.value(QStringLiteral("isEnabled"), true).toBool() ? 1 : 0,
        isDefault ? 1 : 0,
        created,
        now
    })) return false;
    if (saved) {
        QSqlQuery query(*m_database);
        query.prepare(QStringLiteral("SELECT * FROM ai_providers WHERE id = ?"));
        query.addBindValue(id);
        if (query.exec() && query.next()) *saved = providerMap(query);
    }
    emit changed();
    return true;
}

bool AiDatabase::removeProvider(const QString &id)
{
    if (!execute(QStringLiteral("DELETE FROM ai_providers WHERE id = ?"), {id})) return false;
    emit changed();
    return true;
}

bool AiDatabase::setDefaultProvider(const QString &id)
{
    if (!execute(QStringLiteral("BEGIN"))) return false;
    if (!execute(QStringLiteral("UPDATE ai_providers SET is_default = 0"))
        || !execute(QStringLiteral("UPDATE ai_providers SET is_default = 1 WHERE id = ?"), {id})
        || !execute(QStringLiteral("COMMIT"))) {
        execute(QStringLiteral("ROLLBACK"));
        return false;
    }
    emit changed();
    return true;
}

QVariantList AiDatabase::sessions(const QString &projectId) const
{
    QVariantList result;
    if (!m_database || !m_database->isOpen()) return result;
    QSqlQuery query(*m_database);
    query.prepare(QStringLiteral("SELECT * FROM ai_sessions WHERE project_id = ? "
                                 "ORDER BY updated_at_ms DESC"));
    query.addBindValue(projectId);
    if (!query.exec()) {
        setError(query.lastError().text());
        return result;
    }
    while (query.next()) result.append(sessionMap(query));
    return result;
}

bool AiDatabase::saveSession(const QVariantMap &session, QVariantMap *saved)
{
    if (!m_open) return false;
    const QString id = session.value(QStringLiteral("id")).toString();
    const QString projectId = session.value(QStringLiteral("projectId")).toString();
    if (id.isEmpty() || projectId.isEmpty()) {
        setError(QStringLiteral("会话 ID 和项目 ID 不能为空"));
        return false;
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    const qint64 created = session.value(QStringLiteral("createdAtMs"), now).toLongLong();
    const QString sql = QStringLiteral(
        "INSERT INTO ai_sessions (id,project_id,title,provider_id,model_name,transcript_path,message_count,"
        "last_message_at_ms,status,parent_session_id,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?) "
        "ON CONFLICT(id) DO UPDATE SET project_id=excluded.project_id,title=excluded.title,provider_id=excluded.provider_id,"
        "model_name=excluded.model_name,transcript_path=excluded.transcript_path,message_count=excluded.message_count,"
        "last_message_at_ms=excluded.last_message_at_ms,status=excluded.status,parent_session_id=excluded.parent_session_id,"
        "updated_at_ms=excluded.updated_at_ms");
    if (!execute(sql, {
        id, projectId,
        session.value(QStringLiteral("title")).toString(),
        session.value(QStringLiteral("providerId")).toString(),
        session.value(QStringLiteral("modelName")).toString(),
        session.value(QStringLiteral("transcriptPath")).toString(),
        session.value(QStringLiteral("messageCount"), 0).toInt(),
        session.value(QStringLiteral("lastMessageAtMs")),
        session.value(QStringLiteral("status"), QStringLiteral("active")).toString(),
        session.value(QStringLiteral("parentSessionId")),
        created, now
    })) return false;
    if (saved) {
        QSqlQuery query(*m_database);
        query.prepare(QStringLiteral("SELECT * FROM ai_sessions WHERE id = ?"));
        query.addBindValue(id);
        if (query.exec() && query.next()) *saved = sessionMap(query);
    }
    emit changed();
    return true;
}

bool AiDatabase::archiveSession(const QString &id, bool archived)
{
    if (!execute(QStringLiteral("UPDATE ai_sessions SET status = ?, updated_at_ms = ? WHERE id = ?"),
                 {archived ? QStringLiteral("archived") : QStringLiteral("active"),
                  QDateTime::currentMSecsSinceEpoch(), id})) return false;
    emit changed();
    return true;
}

bool AiDatabase::removeSession(const QString &id, QString *transcriptPath)
{
    if (transcriptPath) {
        QSqlQuery query(*m_database);
        query.prepare(QStringLiteral("SELECT transcript_path FROM ai_sessions WHERE id = ?"));
        query.addBindValue(id);
        if (query.exec() && query.next()) *transcriptPath = query.value(0).toString();
    }
    if (!execute(QStringLiteral("DELETE FROM ai_sessions WHERE id = ?"), {id})) return false;
    emit changed();
    return true;
}

QString AiDatabase::resolveTranscriptPath(const QString &relativePath) const
{
    const QString base = QDir(m_dataDirectory).absolutePath();
    const QString path = QDir::cleanPath(QDir(base).filePath(relativePath));
    if (path == base || !path.startsWith(base + QDir::separator())) return {};
    return path;
}

bool AiDatabase::writeTranscript(const QString &relativePath, const QVariantMap &payload)
{
    const QString path = resolveTranscriptPath(relativePath);
    if (path.isEmpty()) {
        setError(QStringLiteral("非法的会话文件路径"));
        return false;
    }
    if (!QDir().mkpath(QFileInfo(path).absolutePath())) {
        setError(QStringLiteral("无法创建会话文件目录"));
        return false;
    }
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        setError(file.errorString());
        return false;
    }
    const QJsonDocument document = QJsonDocument::fromVariant(payload);
    if (file.write(document.toJson(QJsonDocument::Indented)) < 0 || !file.commit()) {
        setError(file.errorString());
        return false;
    }
    return true;
}

QVariantMap AiDatabase::readTranscript(const QString &relativePath) const
{
    const QString path = resolveTranscriptPath(relativePath);
    if (path.isEmpty()) return {};
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) return {};
    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) return {};
    return document.object().toVariantMap();
}

bool AiDatabase::removeTranscript(const QString &relativePath)
{
    const QString path = resolveTranscriptPath(relativePath);
    return !path.isEmpty() && (!QFile::exists(path) || QFile::remove(path));
}

