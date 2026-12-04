#pragma once

#include "LogRuntime.h"
#include "ParamRuntime.h"

class ApplicationRuntime final
{
public:
    explicit ApplicationRuntime(ParamRuntime params = ParamRuntime{});

    ParamRuntime &params() noexcept { return m_params; }
    const ParamRuntime &params() const noexcept { return m_params; }

    LogRuntime &log() noexcept { return m_log; }
    const LogRuntime &log() const noexcept { return m_log; }

private:
    ParamRuntime m_params;
    LogRuntime m_log;
};
