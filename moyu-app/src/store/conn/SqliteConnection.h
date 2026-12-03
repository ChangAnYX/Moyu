#pragma once

#include <QSqlDatabase>
#include <QStringList>
#include <QVariantMap>
#include <QVector>

class SqliteConnection final
{
public:
    SqliteConnection() = default;
    ~SqliteConnection();
    SqliteConnection(const SqliteConnection &) = delete;
    SqliteConnection &operator=(const SqliteConnection &) = delete;

    bool open(const QString &path = {});
    QString error() const { return m_error; }
    bool execute(const QString &sql, const QVariantList &bindings = {});
    QVector<QVariantMap> query(const QString &sql, const QVariantList &bindings = {});
    QVariantMap one(const QString &table, const QString &id);
    QString create(const QString &table, const QVariantMap &fields,
                   const QStringList &allowed, const QStringList &required);
    bool update(const QString &table, const QString &id, const QVariantMap &changes,
                const QStringList &allowed);
    bool setArchived(const QString &table, const QString &id, bool archived);
    bool remove(const QString &table, const QString &id);
    bool begin();
    bool commit();
    void rollback();

private:
    QString m_connectionName;
    QString m_path;
    QString m_error;
    QSqlDatabase m_db;
};
