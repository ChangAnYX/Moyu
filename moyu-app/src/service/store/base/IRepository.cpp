#include "IRepository.h"

#include "service/store/runtime/RepositoryRuntime.h"

IRepository::IRepository(RepositoryRuntime& runtime)
    : m_runtime{runtime}
{

}

SqliteConnection &IRepository::connect() const
{
    return m_runtime.connect();
}

LogRuntime &IRepository::log() const
{
    return m_runtime.log();
}

ParamRuntime &IRepository::params() const
{
    return m_runtime.params();
}
