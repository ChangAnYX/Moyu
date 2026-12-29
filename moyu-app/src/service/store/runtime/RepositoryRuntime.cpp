#include "RepositoryRuntime.h"

RepositoryRuntime::RepositoryRuntime(ApplicationRuntime &runtime, const QString &databasePath)
    :m_runtime(runtime)
{
    m_connect = std::make_unique<SqliteConnection>(databasePath);
}

SqliteConnection &RepositoryRuntime::connect() const
{
    return *m_connect.get();
}

LogRuntime &RepositoryRuntime::log() const
{
    return m_runtime.log();
}

ParamRuntime &RepositoryRuntime::params() const
{
    return m_runtime.params();
}
