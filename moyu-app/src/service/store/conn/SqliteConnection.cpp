#include "SqliteConnection.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSqlError>
#include <QSqlQuery>
#include <QSqlRecord>
#include <QStandardPaths>
#include <QUuid>

SqliteConnection::~SqliteConnection()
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
    const auto version = query(QStringLiteral("PRAGMA user_version"));
    if (version.isEmpty()) return false;
    const int current = version.first().value(QStringLiteral("user_version")).toInt();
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
    QSqlQuery statement(m_db);
    if (!statement.prepare(sql)) { m_error = statement.lastError().text(); return false; }
    for (const QVariant &value : bindings) statement.addBindValue(value);
    if (!statement.exec()) {
        m_error = statement.lastError().text() + QStringLiteral(" [") + sql + ']';
        return false;
    }
    m_error.clear();
    return true;
}

QVector<QVariantMap> SqliteConnection::query(const QString &sql, const QVariantList &bindings)
{
    QVector<QVariantMap> result;
    QSqlQuery statement(m_db);
    if (!statement.prepare(sql)) { m_error = statement.lastError().text(); return result; }
    for (const QVariant &value : bindings) statement.addBindValue(value);
    if (!statement.exec()) {
        m_error = statement.lastError().text() + QStringLiteral(" [") + sql + ']';
        return result;
    }
    const QSqlRecord columns = statement.record();
    while (statement.next()) {
        QVariantMap row;
        for (int i = 0; i < columns.count(); ++i)
            row.insert(columns.fieldName(i), statement.value(i));
        result.append(row);
    }
    m_error.clear();
    return result;
}

QVariantMap SqliteConnection::one(const QString &table, const QString &id)
{
    const auto rows = query(QStringLiteral("SELECT * FROM %1 WHERE id=?").arg(table), {id});
    return rows.isEmpty() ? QVariantMap{} : rows.first();
}

QString SqliteConnection::create(const QString &table, const QVariantMap &fields,
                                 const QStringList &allowed, const QStringList &required)
{
    for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
        if (!allowed.contains(it.key())) {
            m_error = QStringLiteral("Invalid %1 field: %2").arg(table, it.key());
            return {};
        }
    }
    for (const QString &key : required) {
        if (!fields.contains(key) || fields.value(key).toString().trimmed().isEmpty()) {
            m_error = QStringLiteral("Required %1 field is empty: %2").arg(table, key);
            return {};
        }
    }
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    QStringList columns{QStringLiteral("id"), QStringLiteral("created_at_ms"),
                        QStringLiteral("updated_at_ms")};
    QStringList placeholders{QStringLiteral("?"), QStringLiteral("?"), QStringLiteral("?")};
    QVariantList bindings{id, now, now};
    for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
        columns.append(it.key());
        placeholders.append(QStringLiteral("?"));
        bindings.append(it.value());
    }
    const QString sql = QStringLiteral("INSERT INTO %1 (%2) VALUES (%3)")
                            .arg(table, columns.join(','), placeholders.join(','));
    return execute(sql, bindings) ? id : QString{};
}

bool SqliteConnection::update(const QString &table, const QString &id,
                              const QVariantMap &changes, const QStringList &allowed)
{
    if (id.isEmpty() || one(table, id).isEmpty()) {
        m_error = QStringLiteral("%1 record not found: %2").arg(table, id);
        return false;
    }
    if (changes.isEmpty()) return true;
    QStringList assignments;
    QVariantList bindings;
    for (auto it = changes.cbegin(); it != changes.cend(); ++it) {
        if (!allowed.contains(it.key())) {
            m_error = QStringLiteral("Invalid %1 field: %2").arg(table, it.key());
            return false;
        }
        assignments.append(it.key() + QStringLiteral("=?"));
        bindings.append(it.value());
    }
    assignments.append(QStringLiteral("updated_at_ms=?"));
    bindings.append(QDateTime::currentMSecsSinceEpoch());
    bindings.append(id);
    return execute(QStringLiteral("UPDATE %1 SET %2 WHERE id=?")
                       .arg(table, assignments.join(',')), bindings);
}

bool SqliteConnection::setArchived(const QString &table, const QString &id, bool archived)
{
    const QVariantMap row = one(table, id);
    if (row.isEmpty()) {
        m_error = QStringLiteral("%1 record not found: %2").arg(table, id);
        return false;
    }
    if (row.value(QStringLiteral("is_archive")).toBool() == archived) return true;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    return execute(QStringLiteral("UPDATE %1 SET is_archive=?, archived_at_ms=?, "
                                  "updated_at_ms=? WHERE id=?").arg(table),
                   {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, id});
}

bool SqliteConnection::remove(const QString &table, const QString &id)
{
    if (id.isEmpty() || one(table, id).isEmpty()) {
        m_error = QStringLiteral("%1 record not found: %2").arg(table, id);
        return false;
    }
    return execute(QStringLiteral("DELETE FROM %1 WHERE id=?").arg(table), {id});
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
