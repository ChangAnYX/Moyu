#pragma once

#include "LogRuntime.h"
#include "ParamRuntime.h"
#include "service/ai/AiDatabase.h"

class ApplicationRuntime final
{
public:
    explicit ApplicationRuntime() = default;

    ParamRuntime &params() noexcept { return m_params; }
    const ParamRuntime &params() const noexcept { return m_params; }

    LogRuntime &log() noexcept { return m_log; }
    const LogRuntime &log() const noexcept { return m_log; }

    AiDatabase &aiDatabase() noexcept { return m_aiDatabase; }
    const AiDatabase &aiDatabase() const noexcept { return m_aiDatabase; }

private:
    ParamRuntime m_params;
    LogRuntime m_log;
    AiDatabase m_aiDatabase;
};
