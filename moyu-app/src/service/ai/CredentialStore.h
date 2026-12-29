#pragma once

#include <QString>

class CredentialStore final
{
public:
    bool save(const QString &keyRef, const QString &secret, QString *error = nullptr) const;
    QString read(const QString &keyRef, QString *error = nullptr) const;
    bool remove(const QString &keyRef, QString *error = nullptr) const;
    bool exists(const QString &keyRef) const;
};

