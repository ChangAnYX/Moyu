#include "ParamRuntime.h"

#include <utility>

ParamRuntime::ParamRuntime(QString databasePath)
    : m_databasePath(std::move(databasePath))
{
}
