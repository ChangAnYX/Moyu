#pragma once

#include <QString>

class LogRuntime final
{
public:
    void debug(const QString &message) const;
    void info(const QString &message) const;
    void warning(const QString &message) const;
    void error(const QString &message) const;
};
