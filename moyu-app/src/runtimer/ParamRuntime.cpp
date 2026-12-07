#include "ParamRuntime.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QMetaType>
#include <QSaveFile>
#include <QStandardPaths>
#include <cmath>
#include <limits>
#include <utility>

namespace {
constexpr int configVersion = 1;

bool validName(const QString &name)
{
    return !name.isEmpty() && !name.contains(QLatin1Char('/'));
}

bool jsonValue(const QVariant &value)
{
    switch (value.metaType().id()) {
    case QMetaType::QString:
    case QMetaType::Bool:
    case QMetaType::Int:
        return true;
    case QMetaType::LongLong:
        return std::abs(static_cast<double>(value.toLongLong())) <= 9007199254740991.0;
    case QMetaType::Double:
        return std::isfinite(value.toDouble());
    case QMetaType::QStringList:
        return true;
    case QMetaType::QVariantList:
        for (const QVariant &item : value.toList())
            if (!jsonValue(item)) return false;
        return true;
    case QMetaType::QVariantMap:
        for (const QVariant &item : value.toMap())
            if (!jsonValue(item)) return false;
        return true;
    default:
        return false;
    }
}
}

ParamRuntime::ParamRuntime(QString filePath)
    : m_filePath(filePath.isEmpty()
          ? QDir(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation))
                .filePath(QStringLiteral("params.json"))
          : std::move(filePath))
{
}

bool ParamRuntime::normalize(const Parameter &parameter, const QVariant &input,
                             QVariant &output) const
{
    const int type = parameter.defaultValue.metaType().id();
    const int inputType = input.metaType().id();
    switch (type) {
    case QMetaType::QString:
        if (inputType != QMetaType::QString) return false;
        output = input.toString();
        break;
    case QMetaType::Bool:
        if (inputType != QMetaType::Bool) return false;
        output = input.toBool();
        break;
    case QMetaType::Int:
    case QMetaType::LongLong: {
        if (inputType != QMetaType::Int && inputType != QMetaType::LongLong
            && inputType != QMetaType::Double) return false;
        const double number = input.toDouble();
        if (!std::isfinite(number) || std::trunc(number) != number
            || std::abs(number) > 9007199254740991.0
            || (type == QMetaType::Int
                && (number < std::numeric_limits<int>::min()
                    || number > std::numeric_limits<int>::max()))) return false;
        output = type == QMetaType::Int ? QVariant(static_cast<int>(number))
                                         : QVariant(static_cast<qint64>(number));
        break;
    }
    case QMetaType::Double: {
        if (inputType != QMetaType::Int && inputType != QMetaType::LongLong
            && inputType != QMetaType::Double) return false;
        const double number = input.toDouble();
        if (!std::isfinite(number)) return false;
        output = number;
        break;
    }
    case QMetaType::QStringList: {
        if (inputType != QMetaType::QStringList && inputType != QMetaType::QVariantList)
            return false;
        const QVariantList items = input.toList();
        QStringList strings;
        for (const QVariant &item : items) {
            if (item.metaType().id() != QMetaType::QString) return false;
            strings.append(item.toString());
        }
        output = strings;
        break;
    }
    case QMetaType::QVariantList:
        if (inputType != QMetaType::QVariantList) return false;
        output = input;
        break;
    case QMetaType::QVariantMap:
        if (inputType != QMetaType::QVariantMap) return false;
        output = input;
        break;
    default:
        return false;
    }
    return jsonValue(output) && (!parameter.validate || parameter.validate(output));
}

bool ParamRuntime::validateModule(const QString &name, const Module &parameters) const
{
    const QVariantMap saved = m_modules.value(name).toMap();
    for (auto it = parameters.cbegin(); it != parameters.cend(); ++it) {
        QVariant normalized;
        if (!validName(it.key()) || !normalize(it.value(), it.value().defaultValue, normalized))
            return false;
        if (saved.contains(it.key()) && !normalize(it.value(), saved.value(it.key()), normalized))
            return false;
    }
    return true;
}

bool ParamRuntime::registerModule(const QString &name, Module parameters)
{
    if (!validName(name) || m_registry.contains(name) || !validateModule(name, parameters)) {
        m_error = QStringLiteral("Invalid or duplicate parameter module: %1").arg(name);
        return false;
    }
    m_registry.insert(name, std::move(parameters));
    m_error.clear();
    return true;
}

bool ParamRuntime::load()
{
    m_loaded = false;
    QFile file(m_filePath);
    if (!file.exists()) {
        m_unreadableFile = false;
        m_modules.clear();
        m_loaded = true;
        m_error.clear();
        return true;
    }
    if (!file.open(QIODevice::ReadOnly)) {
        m_unreadableFile = true;
        m_error = QStringLiteral("Cannot read parameter file: %1").arg(file.errorString());
        return false;
    }
    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
        m_unreadableFile = true;
        m_error = QStringLiteral("Invalid parameter file: %1").arg(parseError.errorString());
        return false;
    }
    const QVariantMap root = document.object().toVariantMap();
    if (root.value(QStringLiteral("schemaVersion")).toInt() != configVersion
        || root.value(QStringLiteral("modules")).metaType().id() != QMetaType::QVariantMap) {
        m_unreadableFile = true;
        m_error = QStringLiteral("Unsupported parameter file format");
        return false;
    }
    const QVariantMap modules = root.value(QStringLiteral("modules")).toMap();
    for (auto it = modules.cbegin(); it != modules.cend(); ++it) {
        if (it.value().metaType().id() != QMetaType::QVariantMap) {
            m_unreadableFile = true;
            m_error = QStringLiteral("Invalid parameter module: %1").arg(it.key());
            return false;
        }
    }
    const QVariantMap previous = std::exchange(m_modules, modules);
    for (auto it = m_registry.cbegin(); it != m_registry.cend(); ++it) {
        if (!validateModule(it.key(), it.value())) {
            m_modules = previous;
            m_unreadableFile = true;
            m_error = QStringLiteral("Invalid parameters in module: %1").arg(it.key());
            return false;
        }
    }
    m_unreadableFile = false;
    m_loaded = true;
    m_error.clear();
    return true;
}

QVariant ParamRuntime::value(const QString &module, const QString &name) const
{
    if (!m_loaded) return {};
    const auto moduleIt = m_registry.constFind(module);
    if (moduleIt == m_registry.cend()) return {};
    const auto parameterIt = moduleIt->constFind(name);
    if (parameterIt == moduleIt->cend()) return {};
    const QVariantMap saved = m_modules.value(module).toMap();
    if (!saved.contains(name)) return parameterIt->defaultValue;
    QVariant normalized;
    return normalize(*parameterIt, saved.value(name), normalized) ? normalized : QVariant{};
}

bool ParamRuntime::setValue(const QString &module, const QString &name,
                            const QVariant &input)
{
    const auto moduleIt = m_registry.constFind(module);
    if (moduleIt == m_registry.cend() || !moduleIt->contains(name)) {
        m_error = QStringLiteral("Unknown parameter: %1/%2").arg(module, name);
        return false;
    }
    QVariant normalized;
    if (!m_loaded) {
        m_error = QStringLiteral("Parameter file has not been loaded");
        return false;
    }
    if (!normalize(moduleIt->value(name), input, normalized)) {
        m_error = QStringLiteral("Invalid parameter value: %1/%2").arg(module, name);
        return false;
    }
    QVariantMap saved = m_modules.value(module).toMap();
    saved.insert(name, normalized);
    m_modules.insert(module, saved);
    m_error.clear();
    return true;
}

bool ParamRuntime::save()
{
    if (!m_loaded) {
        m_error = QStringLiteral("Parameter file has not been loaded");
        return false;
    }
    if (m_unreadableFile) {
        m_error = QStringLiteral("Refusing to overwrite an unreadable parameter file");
        return false;
    }
    if (!QDir().mkpath(QFileInfo(m_filePath).absolutePath())) {
        m_error = QStringLiteral("Cannot create parameter directory: %1").arg(m_filePath);
        return false;
    }
    QSaveFile file(m_filePath);
    if (!file.open(QIODevice::WriteOnly)) {
        m_error = QStringLiteral("Cannot write parameter file: %1").arg(file.errorString());
        return false;
    }
    const QJsonDocument document = QJsonDocument::fromVariant(
        QVariantMap{{QStringLiteral("schemaVersion"), configVersion},
                    {QStringLiteral("modules"), m_modules}});
    const QByteArray data = document.toJson(QJsonDocument::Indented);
    if (file.write(data) != data.size() || !file.commit()) {
        m_error = QStringLiteral("Cannot commit parameter file: %1").arg(file.errorString());
        return false;
    }
    m_error.clear();
    return true;
}
