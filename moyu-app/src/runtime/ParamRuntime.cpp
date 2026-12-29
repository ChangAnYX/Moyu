#include "ParamRuntime.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QMetaType>
#include <QRegularExpression>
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

QString settingKey(const QString &module, const QString &name)
{
    return module + QLatin1Char('/') + name;
}

QString editorName(ParamRuntime::Editor editor, int type)
{
    switch (editor) {
    case ParamRuntime::Editor::Color: return QStringLiteral("color");
    case ParamRuntime::Editor::FilePath: return QStringLiteral("filePath");
    case ParamRuntime::Editor::DirectoryPath: return QStringLiteral("directoryPath");
    case ParamRuntime::Editor::Choice: return QStringLiteral("choice");
    case ParamRuntime::Editor::Auto:
        if (type == QMetaType::Bool) return QStringLiteral("boolean");
        if (type == QMetaType::QString) return QStringLiteral("text");
        return QStringLiteral("number");
    }
    return {};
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

ParamRuntime::ParamRuntime(QString filePath, QObject *parent)
    : QObject(parent)
    , m_filePath(filePath.isEmpty()
          ? QDir(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation))
                .filePath(QStringLiteral("params.json"))
          : std::move(filePath))
{
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(180);
    connect(&m_saveTimer, &QTimer::timeout, this, [this] { save(); });
}

ParamRuntime::~ParamRuntime()
{
    if (m_dirty) save();
}

void ParamRuntime::setError(const QString &message)
{
    const QString effective = m_saveError.isEmpty() ? message : m_saveError;
    if (m_error == effective) return;
    m_error = effective;
    emit errorChanged();
}

void ParamRuntime::scheduleSave()
{
    m_dirty = true;
    m_saveTimer.start();
}

bool ParamRuntime::normalize(const Parameter &parameter, const QVariant &input,
                             QVariant &output) const
{
    const int type = parameter.valueType.isValid() ? parameter.valueType.id()
                                                   : parameter.defaultValue.metaType().id();
    const int inputType = input.metaType().id();
    // An invalid default is an intentional absence of an override.
    if (parameter.valueType.isValid() && !parameter.defaultValue.isValid()
        && input.isNull()) {
        output = {};
        return true;
    }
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
    if (!jsonValue(output)) return false;
    if (parameter.editor == Editor::Color) {
        static const QRegularExpression pattern(
            QStringLiteral("^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$"));
        if (!pattern.match(output.toString()).hasMatch()) return false;
    } else if (parameter.editor == Editor::Choice && !parameter.options.contains(output)) {
        return false;
    }
    return !parameter.validate || parameter.validate(output);
}

bool ParamRuntime::validSetting(const Parameter &parameter) const
{
    const int type = parameter.valueType.isValid() ? parameter.valueType.id()
                                                   : parameter.defaultValue.metaType().id();
    if (parameter.valueType.isValid() && parameter.defaultValue.isValid()
        && parameter.defaultValue.metaType() != parameter.valueType) return false;
    const bool scalar = type == QMetaType::Bool || type == QMetaType::Int
        || type == QMetaType::LongLong || type == QMetaType::Double
        || type == QMetaType::QString;
    if (!scalar) return false;
    if ((parameter.editor == Editor::Color || parameter.editor == Editor::FilePath
         || parameter.editor == Editor::DirectoryPath) && type != QMetaType::QString)
        return false;
    if (parameter.editor == Editor::Choice) {
        if (parameter.options.isEmpty()
            || !parameter.options.contains(parameter.defaultValue)) return false;
        for (const QVariant &option : parameter.options)
            if (option.metaType().id() != type || !jsonValue(option)) return false;
    } else if (!parameter.options.isEmpty()) {
        return false;
    }
    return parameter.editor == Editor::Auto || parameter.editor == Editor::Color
        || parameter.editor == Editor::FilePath || parameter.editor == Editor::DirectoryPath
        || parameter.editor == Editor::Choice;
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
        setError(QStringLiteral("Invalid or duplicate parameter module: %1").arg(name));
        return false;
    }
    m_registry.insert(name, std::move(parameters));
    setError({});
    emit registryChanged();
    return true;
}

bool ParamRuntime::registerSetting(const QString &module, const QString &name,
                                   Parameter parameter)
{
    if (!validName(module) || !validName(name)
        || (m_registry.contains(module) && m_registry.value(module).contains(name))
        || !validSetting(parameter)
        || !validateModule(module, Module{{name, parameter}})) {
        setError(QStringLiteral("Invalid or duplicate setting: %1/%2").arg(module, name));
        return false;
    }
    m_registry[module].insert(name, std::move(parameter));
    m_settingKeys.insert(settingKey(module, name));
    setError({});
    emit registryChanged();
    return true;
}

bool ParamRuntime::isSetting(const QString &module, const QString &name) const
{
    return m_settingKeys.contains(settingKey(module, name));
}

QVariantList ParamRuntime::settings() const
{
    QVariantList result;
    for (auto module = m_registry.cbegin(); module != m_registry.cend(); ++module) {
        for (auto item = module->cbegin(); item != module->cend(); ++item) {
            if (!m_settingKeys.contains(settingKey(module.key(), item.key()))) continue;
            const Parameter &parameter = item.value();
            result.append(QVariantMap{
                {QStringLiteral("module"), module.key()},
                {QStringLiteral("name"), item.key()},
                {QStringLiteral("label"), parameter.label.isEmpty() ? item.key() : parameter.label},
                {QStringLiteral("editor"), editorName(parameter.editor,
                                                     parameter.valueType.isValid()
                                                         ? parameter.valueType.id()
                                                         : parameter.defaultValue.metaType().id())},
                {QStringLiteral("defaultValue"), parameter.defaultValue},
                {QStringLiteral("options"), parameter.options}
            });
        }
    }
    return result;
}

bool ParamRuntime::load()
{
    const bool wasLoaded = m_loaded;
    const QVariantMap previousModules = m_modules;
    if (m_dirty) {
        setError(QStringLiteral("Cannot reload unsaved parameter values"));
        return false;
    }
    QFile file(m_filePath);
    if (!file.exists()) {
        m_unreadableFile = false;
        m_modules.clear();
        m_loaded = true;
        m_saveError.clear();
        setError({});
        if (wasLoaded) {
            for (auto module = m_registry.cbegin(); module != m_registry.cend(); ++module)
                for (auto item = module->cbegin(); item != module->cend(); ++item)
                    if (previousModules.value(module.key()).toMap().value(item.key(), item->defaultValue)
                        != item->defaultValue)
                        emit valueChanged(module.key(), item.key(), item->defaultValue);
        }
        return true;
    }
    if (!file.open(QIODevice::ReadOnly)) {
        m_unreadableFile = true;
        m_loaded = false;
        setError(QStringLiteral("Cannot read parameter file: %1").arg(file.errorString()));
        return false;
    }
    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
        m_unreadableFile = true;
        m_loaded = false;
        setError(QStringLiteral("Invalid parameter file: %1").arg(parseError.errorString()));
        return false;
    }
    const QVariantMap root = document.object().toVariantMap();
    if (root.value(QStringLiteral("schemaVersion")).toInt() != configVersion
        || root.value(QStringLiteral("modules")).metaType().id() != QMetaType::QVariantMap) {
        m_unreadableFile = true;
        m_loaded = false;
        setError(QStringLiteral("Unsupported parameter file format"));
        return false;
    }
    const QVariantMap modules = root.value(QStringLiteral("modules")).toMap();
    for (auto it = modules.cbegin(); it != modules.cend(); ++it) {
        if (it.value().metaType().id() != QMetaType::QVariantMap) {
            m_unreadableFile = true;
            m_loaded = false;
            setError(QStringLiteral("Invalid parameter module: %1").arg(it.key()));
            return false;
        }
    }
    m_modules = modules;
    for (auto it = m_registry.cbegin(); it != m_registry.cend(); ++it) {
        if (!validateModule(it.key(), it.value())) {
            m_modules = previousModules;
            m_unreadableFile = true;
            m_loaded = false;
            setError(QStringLiteral("Invalid parameters in module: %1").arg(it.key()));
            return false;
        }
    }
    m_unreadableFile = false;
    m_loaded = true;
    m_saveError.clear();
    setError({});
    if (wasLoaded) {
        for (auto module = m_registry.cbegin(); module != m_registry.cend(); ++module)
            for (auto item = module->cbegin(); item != module->cend(); ++item)
                if (previousModules.value(module.key()).toMap().value(item.key(), item->defaultValue)
                    != value(module.key(), item.key()))
                    emit valueChanged(module.key(), item.key(), value(module.key(), item.key()));
    }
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
        setError(QStringLiteral("Unknown parameter: %1/%2").arg(module, name));
        return false;
    }
    QVariant normalized;
    if (!m_loaded) {
        setError(QStringLiteral("Parameter file has not been loaded"));
        return false;
    }
    if (!normalize(moduleIt->value(name), input, normalized)) {
        setError(QStringLiteral("Invalid parameter value: %1/%2").arg(module, name));
        return false;
    }
    QVariantMap saved = m_modules.value(module).toMap();
    const QVariant previous = value(module, name);
    if (saved.contains(name) && saved.value(name) == normalized) {
        setError({});
        return true;
    }
    saved.insert(name, normalized);
    m_modules.insert(module, saved);
    setError({});
    scheduleSave();
    if (previous != normalized) emit valueChanged(module, name, normalized);
    return true;
}

bool ParamRuntime::resetValue(const QString &module, const QString &name)
{
    const auto moduleIt = m_registry.constFind(module);
    if (moduleIt == m_registry.cend() || !moduleIt->contains(name)) {
        setError(QStringLiteral("Unknown parameter: %1/%2").arg(module, name));
        return false;
    }
    if (!m_loaded) {
        setError(QStringLiteral("Parameter file has not been loaded"));
        return false;
    }
    QVariantMap saved = m_modules.value(module).toMap();
    if (!saved.contains(name)) {
        setError({});
        return true;
    }
    const QVariant previous = value(module, name);
    saved.remove(name);
    if (saved.isEmpty()) m_modules.remove(module);
    else m_modules.insert(module, saved);
    setError({});
    const QVariant current = moduleIt->value(name).defaultValue;
    scheduleSave();
    if (previous != current) emit valueChanged(module, name, current);
    return true;
}

bool ParamRuntime::hasStoredValue(const QString &module, const QString &name) const
{
    return m_loaded && m_modules.value(module).toMap().contains(name);
}

bool ParamRuntime::save()
{
    const auto fail = [this](const QString &message) {
        m_saveError = message;
        setError(message);
        return false;
    };
    if (!m_loaded) {
        return fail(QStringLiteral("Parameter file has not been loaded"));
    }
    if (m_unreadableFile) {
        return fail(QStringLiteral("Refusing to overwrite an unreadable parameter file"));
    }
    if (!QDir().mkpath(QFileInfo(m_filePath).absolutePath())) {
        return fail(QStringLiteral("Cannot create parameter directory: %1").arg(m_filePath));
    }
    QSaveFile file(m_filePath);
    if (!file.open(QIODevice::WriteOnly)) {
        return fail(QStringLiteral("Cannot write parameter file: %1").arg(file.errorString()));
    }
    const QJsonDocument document = QJsonDocument::fromVariant(
        QVariantMap{{QStringLiteral("schemaVersion"), configVersion},
                    {QStringLiteral("modules"), m_modules}});
    const QByteArray data = document.toJson(QJsonDocument::Indented);
    if (file.write(data) != data.size() || !file.commit()) {
        return fail(QStringLiteral("Cannot commit parameter file: %1").arg(file.errorString()));
    }
    m_dirty = false;
    m_saveTimer.stop();
    m_saveError.clear();
    setError({});
    return true;
}
