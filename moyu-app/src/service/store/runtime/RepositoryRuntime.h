#ifndef REPOSITORYRUNTIME_H
#define REPOSITORYRUNTIME_H

#include "runtime/ApplicationRuntime.h"
#include "service/store/conn/SqliteConnection.h"

#include <memory>

class RepositoryRuntime
{
public:
    explicit RepositoryRuntime(ApplicationRuntime &runtime, const QString &databasePath = {});

    SqliteConnection &connect() const;
    LogRuntime &log() const;
    ParamRuntime &params() const;

private:
    ApplicationRuntime& m_runtime;
    std::unique_ptr<SqliteConnection> m_connect;
};

#endif // REPOSITORYRUNTIME_H
