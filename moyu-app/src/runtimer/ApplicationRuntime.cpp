#include "ApplicationRuntime.h"

#include <utility>

ApplicationRuntime::ApplicationRuntime(ParamRuntime params)
    : m_params(std::move(params))
{
}
