#include "ParamController.h"

#include "runtime/ApplicationRuntime.h"

ParamController::ParamController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent)
{
    ParamRuntime &params = runtime.params();
    connect(&params, &ParamRuntime::registryChanged, this, [this] {
        emit registryChanged();
        emit settingsChanged();
    });
    connect(&params, &ParamRuntime::valueChanged, this,
            [this](const QString &module, const QString &name, const QVariant &value) {
        if (!m_runtime.params().isSetting(module, name)) return;
        emit valueChanged(module, name, value);
        emit settingsChanged();
    });
    connect(&params, &ParamRuntime::errorChanged, this, &ParamController::errorChanged);
}

QVariantList ParamController::settings() const
{
    QVariantList result = m_runtime.params().settings();
    for (QVariant &item : result) {
        QVariantMap row = item.toMap();
        row.insert(QStringLiteral("value"), m_runtime.params().value(
                       row.value(QStringLiteral("module")).toString(),
                       row.value(QStringLiteral("name")).toString()));
        item = row;
    }
    return result;
}

QString ParamController::error() const
{
    return m_runtime.params().error();
}

QString ParamController::filePath() const
{
    return m_runtime.params().filePath();
}

QVariant ParamController::value(const QString &module, const QString &name) const
{
    return m_runtime.params().isSetting(module, name)
        ? m_runtime.params().value(module, name) : QVariant{};
}

QVariantMap ParamController::setValue(const QString &module, const QString &name,
                                     const QVariant &value)
{
    ParamRuntime &params = m_runtime.params();
    if (!params.isSetting(module, name))
        return reply(ResponseCode::NotFound, {}, QStringLiteral("Setting not found"));
    if (!params.setValue(module, name, value))
        return reply(ResponseCode::BadRequest, {}, params.error());
    return reply(ResponseCode::Ok, params.value(module, name));
}

QVariantMap ParamController::resetValue(const QString &module, const QString &name)
{
    ParamRuntime &params = m_runtime.params();
    if (!params.isSetting(module, name))
        return reply(ResponseCode::NotFound, {}, QStringLiteral("Setting not found"));
    if (!params.resetValue(module, name))
        return reply(ResponseCode::BadRequest, {}, params.error());
    return reply(ResponseCode::Ok, params.value(module, name));
}

QVariantMap ParamController::flush()
{
    ParamRuntime &params = m_runtime.params();
    if (!params.save()) return reply(ResponseCode::StorageError, {}, params.error());
    return reply(ResponseCode::Ok);
}

QString ParamController::localPath(const QUrl &url) const
{
    return url.isLocalFile() ? url.toLocalFile() : QString{};
}
