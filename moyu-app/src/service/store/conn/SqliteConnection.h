#pragma once

#include <QSqlDatabase>
#include <QSqlQuery>
#include <QVariantList>

class ProjectRepository;
class WritingRepository;
class StoryRepository;
class TimelineRepository;
class VersionRepository;
class IdeaRepository;
class GenericRepository;

class SqliteConnection final
{
public:
    ~SqliteConnection();
    SqliteConnection(const SqliteConnection &) = delete;
    SqliteConnection &operator=(const SqliteConnection &) = delete;

    static bool configurePath(const QString &path);
    static void shutdown();
    QString error() const { return m_error; }
    bool execute(const QString &sql, const QVariantList &bindings = {});
    QSqlQuery query(const QString &sql, const QVariantList &bindings = {});
    bool begin();
    bool commit();
    void rollback();

private:
    friend class ProjectRepository;
    friend class WritingRepository;
    friend class StoryRepository;
    friend class TimelineRepository;
    friend class VersionRepository;
    friend class IdeaRepository;
    friend class GenericRepository;

    SqliteConnection() = default;
    static SqliteConnection &instance();
    void close();
    bool open(const QString &path = {});

    static QString s_configuredPath;
    static bool s_connectionRequested;
    QString m_connectionName;
    QString m_path;
    QString m_error;
    QSqlDatabase m_db;
};
