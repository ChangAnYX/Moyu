#pragma once

#include <QString>

class ParamRuntime final
{
public:
    explicit ParamRuntime(QString databasePath = {});

    const QString &databasePath() const noexcept { return m_databasePath; }

private:
    QString m_databasePath;
};
