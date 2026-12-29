#include "IController.h"

#include "runtime/ApplicationRuntime.h"
#include "service/store/runtime/RepositoryRuntime.h"

IController::IController(ApplicationRuntime &runtime, QObject *parent)
    : QObject(parent), m_runtime(runtime) {}

IController::~IController() = default;


QVariantMap IController::reply(ResponseCode code, const QVariant &data, const QString &message)
{
    return {{QStringLiteral("code"), static_cast<int>(code)},
            {QStringLiteral("data"), data},
            {QStringLiteral("message"), message}};
}

QVariantMap IController::failure(const std::exception &error)
{
    const QString message = QString::fromUtf8(error.what());
    m_runtime.log().error(message);
    return reply(ResponseCode::StorageError, {}, message);
}

RepositoryRuntime &IController::repositoryRuntime()
{
    if (!m_repositoryRuntime)
        m_repositoryRuntime = std::make_unique<RepositoryRuntime>(m_runtime);
    return *m_repositoryRuntime;
}
