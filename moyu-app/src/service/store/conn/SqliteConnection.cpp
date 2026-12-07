#include "SqliteConnection.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSqlError>
#include <QStandardPaths>
#include <QStringList>
#include <QUuid>

QString SqliteConnection::s_configuredPath;
bool SqliteConnection::s_connectionRequested = false;

bool SqliteConnection::configurePath(const QString &path)
{
    if (s_connectionRequested) return path == s_configuredPath;
    s_configuredPath = path;
    return true;
}

SqliteConnection &SqliteConnection::instance()
{
    s_connectionRequested = true;
    static SqliteConnection connection;
    static const bool opened = connection.open(s_configuredPath);
    if (!opened)
        qFatal("SQLite initialization failed: %s", qPrintable(connection.error()));
    return connection;
}

SqliteConnection::~SqliteConnection()
{
    close();
}

void SqliteConnection::shutdown()
{
    if (s_connectionRequested) instance().close();
}

void SqliteConnection::close()
{
    if (!m_db.isValid()) return;
    m_db.close();
    m_db = QSqlDatabase{};
    QSqlDatabase::removeDatabase(m_connectionName);
}

bool SqliteConnection::open(const QString &path)
{
    if (m_db.isOpen()) return true;
    m_path = path.isEmpty()
        ? QDir(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation))
              .filePath(QStringLiteral("moyu.sqlite")) : path;
    if (m_path != QLatin1String(":memory:")
        && !QDir().mkpath(QFileInfo(m_path).absolutePath())) {
        m_error = QStringLiteral("Cannot create SQLite directory: %1").arg(m_path);
        return false;
    }
    m_connectionName = QStringLiteral("moyu-%1")
                           .arg(QUuid::createUuid().toString(QUuid::WithoutBraces));
    m_db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connectionName);
    m_db.setDatabaseName(m_path);
    if (!m_db.open()) { m_error = m_db.lastError().text(); return false; }
    if (!execute(QStringLiteral("PRAGMA foreign_keys = ON"))
        || !execute(QStringLiteral("PRAGMA busy_timeout = 5000"))) return false;
    if (m_path != QLatin1String(":memory:")
        && !execute(QStringLiteral("PRAGMA journal_mode = WAL"))) return false;
    auto version = query(QStringLiteral("PRAGMA user_version"));
    if (!version.isActive()) return false;
    if (!version.next()) {
        m_error = QStringLiteral("Cannot read SQLite schema version");
        return false;
    }
    const int current = version.value(0).toInt();
    version.finish();
    if (current > 1) {
        m_error = QStringLiteral("Unsupported SQLite schema version: %1").arg(current);
        return false;
    }
    if (current == 1) return true;
    QFile schema(QStringLiteral(":/res/sql/001-schema.sql"));
    if (!schema.open(QIODevice::ReadOnly)) {
        m_error = QStringLiteral("Cannot read embedded 001-schema.sql");
        return false;
    }
    if (!begin()) return false;
    const QStringList statements = QString::fromUtf8(schema.readAll()).split(';');
    for (const QString &statement : statements) {
        if (statement.trimmed().isEmpty()) continue;
        if (!execute(statement)) { rollback(); return false; }
    }
    if (!execute(QStringLiteral("PRAGMA user_version = 1"))) { rollback(); return false; }
    return commit();
}

bool SqliteConnection::execute(const QString &sql, const QVariantList &bindings)
{
    return query(sql, bindings).isActive();
}

QSqlQuery SqliteConnection::query(const QString &sql, const QVariantList &bindings)
{
    QSqlQuery statement(m_db);
    if (!statement.prepare(sql)) {
        m_error = statement.lastError().text() + QStringLiteral(" [") + sql + ']';
        return statement;
    }
    for (const QVariant &value : bindings) statement.addBindValue(value);
    if (!statement.exec()) {
        m_error = statement.lastError().text() + QStringLiteral(" [") + sql + ']';
        return statement;
    }
    m_error.clear();
    return statement;
}

bool SqliteConnection::begin()
{
    if (m_db.transaction()) return true;
    m_error = m_db.lastError().text();
    return false;
}

bool SqliteConnection::commit()
{
    if (m_db.commit()) return true;
    m_error = m_db.lastError().text();
    return false;
}

void SqliteConnection::rollback() { m_db.rollback(); }
