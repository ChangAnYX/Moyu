#include "CredentialStore.h"

#include <QByteArray>

#ifdef Q_OS_WIN
#include <windows.h>
#include <wincred.h>
#endif

namespace {
void setError(QString *error, const QString &message)
{
    if (error) *error = message;
}
}

bool CredentialStore::save(const QString &keyRef, const QString &secret, QString *error) const
{
    if (keyRef.isEmpty()) {
        setError(error, QStringLiteral("凭据引用不能为空"));
        return false;
    }
#ifdef Q_OS_WIN
    const QByteArray bytes = secret.toUtf8();
    const std::wstring target = keyRef.toStdWString();
    CREDENTIALW credential{};
    credential.Type = CRED_TYPE_GENERIC;
    credential.TargetName = const_cast<LPWSTR>(target.c_str());
    credential.CredentialBlobSize = static_cast<DWORD>(bytes.size());
    credential.CredentialBlob = reinterpret_cast<LPBYTE>(const_cast<char *>(bytes.constData()));
    credential.Persist = CRED_PERSIST_LOCAL_MACHINE;
    if (!CredWriteW(&credential, 0)) {
        setError(error, QStringLiteral("无法写入 Windows 凭据存储（错误码 %1）")
                         .arg(GetLastError()));
        return false;
    }
    return true;
#else
    Q_UNUSED(secret)
    setError(error, QStringLiteral("当前平台暂未实现系统凭据存储"));
    return false;
#endif
}

QString CredentialStore::read(const QString &keyRef, QString *error) const
{
#ifdef Q_OS_WIN
    PCREDENTIALW credential = nullptr;
    const std::wstring target = keyRef.toStdWString();
    if (!CredReadW(target.c_str(), CRED_TYPE_GENERIC, 0, &credential)) {
        if (GetLastError() == ERROR_NOT_FOUND) return {};
        setError(error, QStringLiteral("无法读取 Windows 凭据存储（错误码 %1）")
                         .arg(GetLastError()));
        return {};
    }
    const QByteArray bytes(reinterpret_cast<const char *>(credential->CredentialBlob),
                           static_cast<int>(credential->CredentialBlobSize));
    const QString result = QString::fromUtf8(bytes);
    CredFree(credential);
    return result;
#else
    Q_UNUSED(keyRef)
    setError(error, QStringLiteral("当前平台暂未实现系统凭据存储"));
    return {};
#endif
}

bool CredentialStore::remove(const QString &keyRef, QString *error) const
{
#ifdef Q_OS_WIN
    if (!CredDeleteW(keyRef.toStdWString().c_str(), CRED_TYPE_GENERIC, 0)) {
        const DWORD code = GetLastError();
        if (code == ERROR_NOT_FOUND) return true;
        setError(error, QStringLiteral("无法删除 Windows 凭据存储内容（错误码 %1）").arg(code));
        return false;
    }
    return true;
#else
    Q_UNUSED(keyRef)
    setError(error, QStringLiteral("当前平台暂未实现系统凭据存储"));
    return false;
#endif
}

bool CredentialStore::exists(const QString &keyRef) const
{
#ifdef Q_OS_WIN
    PCREDENTIALW credential = nullptr;
    const bool found = CredReadW(keyRef.toStdWString().c_str(), CRED_TYPE_GENERIC, 0, &credential);
    if (found) CredFree(credential);
    return found;
#else
    Q_UNUSED(keyRef)
    return false;
#endif
}

