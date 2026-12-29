#pragma once

#include <QSqlDatabase>
#include <QSqlQuery>
#include <QVariantList>

class SqliteConnection final
{
public:
    explicit SqliteConnection(const QString &path = {});
    ~SqliteConnection();
    SqliteConnection(const SqliteConnection &) = delete;
    SqliteConnection &operator=(const SqliteConnection &) = delete;

    QString error() const { return m_error; }
    bool execute(const QString &sql, const QVariantList &bindings = {});
    QSqlQuery query(const QString &sql, const QVariantList &bindings = {});
    bool begin();
    bool commit();
    void rollback();

private:
    void close();
    bool open(const QString &path = {});

    QString m_connectionName;
    QString m_path;
    QString m_error;
    QSqlDatabase m_db;
};
