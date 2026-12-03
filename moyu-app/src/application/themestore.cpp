#include "themestore.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlEngine>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSettings>
#include <QStandardPaths>
#include <QSet>
#include <cmath>

namespace {
const QSet<QString> &designColors()
{
    static const QSet<QString> keys = {
        "panel", "panelRaised", "panelHover", "border", "borderStrong",
        "text", "muted", "dim", "blue", "blueWash", "inputBackground",
        "sidebar", "selectionBorder", "scrim", "scrimModeless", "primaryText"
    };
    return keys;
}

const QSet<QString> &designMetrics()
{
    static const QSet<QString> keys = {
        "panelPadding", "buttonHeight", "menuItemHeight",
        "scrollbarWidth", "motionFast", "motionNormal", "motionSlow",
        "fontScalePercent"
    };
    return keys;
}

const QSet<QString> &appColors()
{
    static const QSet<QString> keys = {
        "background", "topbar", "mint", "amber", "violet", "danger",
        "selection", "dangerSurface", "dangerText", "successSurface", "scrimSoft",
        "timelineEventSurface", "timelineEventBorder", "timelineEventCaption",
        "relationshipTimelineSurface", "relationshipTimelineBorder",
        "relationshipTimelineSelected", "relationshipTimelineCaption"
    };
    return keys;
}

const QSet<QString> &appMetrics()
{
    static const QSet<QString> keys = {
        "panelPadding", "compactButtonHeight", "controlSpacing", "sectionSpacing", "pageMargin",
        "pageSpacing", "pageHeaderHeight", "pageHeaderSpacing",
        "timelineRowHeight", "timelinePointWidth"
    };
    return keys;
}

const QSet<QString> &keysFor(const QString &scope, bool colors)
{
    if (scope == QLatin1String("designKit"))
        return colors ? designColors() : designMetrics();
    if (scope == QLatin1String("app"))
        return colors ? appColors() : appMetrics();
    static const QSet<QString> empty;
    return empty;
}

bool validColor(const QString &value)
{
    static const QRegularExpression pattern(QStringLiteral("^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$"));
    return pattern.match(value).hasMatch();
}

bool validMetric(const QString &name, int value)
{
    if (name == QLatin1String("fontScalePercent"))
        return value >= 75 && value <= 150;
    if (name == QLatin1String("timelinePointWidth"))
        return value >= 80 && value <= 500;
    if (name == QLatin1String("timelineRowHeight")
        || name == QLatin1String("pageHeaderHeight"))
        return value >= 40 && value <= 240;
    if (name == QLatin1String("buttonHeight")
        || name == QLatin1String("compactButtonHeight")
        || name == QLatin1String("menuItemHeight"))
        return value >= 20 && value <= 80;
    if (name == QLatin1String("scrollbarWidth"))
        return value >= 4 && value <= 32;
    if (name.startsWith(QLatin1String("motion")))
        return value >= 0 && value <= 1000;
    return value >= 0 && value <= 200;
}

QVariantMap emptyScope()
{
    return {{QStringLiteral("colors"), QVariantMap{}},
            {QStringLiteral("metrics"), QVariantMap{}}};
}

QVariantMap defaults()
{
    return {{QStringLiteral("schemaVersion"), 2},
            {QStringLiteral("cornerRadius"), 8},
            {QStringLiteral("themeId"), QStringLiteral("dark")},
            {QStringLiteral("designKit"), emptyScope()},
            {QStringLiteral("app"), emptyScope()}};
}

QVariantMap normalized(const QVariantMap &source)
{
    QVariantMap result = defaults();
    const bool legacy = source.value(QStringLiteral("schemaVersion")).toInt() == 1;
    const QVariantMap legacyDesign = source.value(QStringLiteral("designKit")).toMap();
    const QVariantMap legacyMetrics = legacyDesign.value(QStringLiteral("metrics")).toMap();
    const QVariant radiusValue = legacy
        ? legacyMetrics.value(QStringLiteral("radius"),
              legacyMetrics.value(QStringLiteral("controlRadius"),
                  source.value(QStringLiteral("styleId")).toString() == QLatin1String("sharp")
                      ? QVariant(3) : QVariant(8)))
        : source.value(QStringLiteral("cornerRadius"));
    bool radiusOk = false;
    const int radius = radiusValue.toInt(&radiusOk);
    if (radiusOk && radiusValue.metaType().id() != QMetaType::Bool
        && radiusValue.metaType().id() != QMetaType::QString && radius >= 0 && radius <= 32)
        result.insert(QStringLiteral("cornerRadius"), radius);
    const QString theme = source.value(QStringLiteral("themeId")).toString();
    if (theme == QLatin1String("light"))
        result.insert(QStringLiteral("themeId"), theme);

    QVariantMap incomingApp = source.value(QStringLiteral("app")).toMap();
    QVariantMap incomingAppMetrics = incomingApp.value(QStringLiteral("metrics")).toMap();
    if (!incomingAppMetrics.contains(QStringLiteral("compactButtonHeight"))
        && legacyMetrics.contains(QStringLiteral("compactButtonHeight"))) {
        incomingAppMetrics.insert(QStringLiteral("compactButtonHeight"),
                                  legacyMetrics.value(QStringLiteral("compactButtonHeight")));
        incomingApp.insert(QStringLiteral("metrics"), incomingAppMetrics);
    }
    if (legacy) {
        for (const QString key : appColors()) {
            QVariantMap colors = incomingApp.value(QStringLiteral("colors")).toMap();
            if (!colors.contains(key) && legacyDesign.value(QStringLiteral("colors")).toMap().contains(key)) {
                colors.insert(key, legacyDesign.value(QStringLiteral("colors")).toMap().value(key));
                incomingApp.insert(QStringLiteral("colors"), colors);
            }
        }
        for (const QString key : appMetrics()) {
            QVariantMap metrics = incomingApp.value(QStringLiteral("metrics")).toMap();
            if (!metrics.contains(key) && legacyMetrics.contains(key)) {
                metrics.insert(key, legacyMetrics.value(key));
                incomingApp.insert(QStringLiteral("metrics"), metrics);
            }
        }
    }

    for (const QString scopeName : {QStringLiteral("designKit"), QStringLiteral("app")}) {
        const QVariantMap incoming = scopeName == QLatin1String("app")
            ? incomingApp : source.value(scopeName).toMap();
        QVariantMap scope = emptyScope();
        QVariantMap colors;
        const QVariantMap inputColors = incoming.value(QStringLiteral("colors")).toMap();
        for (auto it = inputColors.cbegin(); it != inputColors.cend(); ++it) {
            const QString color = it.value().toString();
            if (keysFor(scopeName, true).contains(it.key()) && validColor(color))
                colors.insert(it.key(), color.toLower());
        }
        QVariantMap metrics;
        const QVariantMap inputMetrics = incoming.value(QStringLiteral("metrics")).toMap();
        for (auto it = inputMetrics.cbegin(); it != inputMetrics.cend(); ++it) {
            if (it.value().metaType().id() == QMetaType::Bool
                || it.value().metaType().id() == QMetaType::QString)
                continue;
            bool ok = false;
            const double number = it.value().toDouble(&ok);
            if (keysFor(scopeName, false).contains(it.key()) && ok && std::isfinite(number)
                && std::trunc(number) == number && number >= 0 && number <= 1000
                && validMetric(it.key(), static_cast<int>(number))) {
                metrics.insert(it.key(), static_cast<int>(number));
            }
        }
        scope.insert(QStringLiteral("colors"), colors);
        scope.insert(QStringLiteral("metrics"), metrics);
        result.insert(scopeName, scope);
    }
    return result;
}
}

ThemeStore *ThemeStoreQml::instance = nullptr;

ThemeStore *ThemeStoreQml::create(QQmlEngine *engine, QJSEngine *)
{
    Q_ASSERT(instance);
    QQmlEngine::setObjectOwnership(instance, QQmlEngine::CppOwnership);
    Q_UNUSED(engine);
    return instance;
}

ThemeStore::ThemeStore(const QString &filePath, QObject *parent)
    : QObject(parent)
    , m_config(defaults())
    , m_filePath(filePath.isEmpty()
          ? QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation)
                + QStringLiteral("/theme.json")
          : filePath)
{
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(180);
    connect(&m_saveTimer, &QTimer::timeout, this, [this] { flush(); });
    load(filePath.isEmpty());
}

ThemeStore::~ThemeStore()
{
    if (m_dirty)
        flush();
}

void ThemeStore::setError(const QString &message)
{
    if (m_error == message)
        return;
    m_error = message;
    emit errorChanged();
}

void ThemeStore::load(bool migrateLegacy)
{
    QFile file(m_filePath);
    if (file.exists()) {
        if (!file.open(QIODevice::ReadOnly)) {
            m_unreadableFile = true;
            setError(QStringLiteral("无法读取主题文件：") + file.errorString());
            return;
        }
        QJsonParseError error;
        const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
        if (error.error != QJsonParseError::NoError || !document.isObject()) {
            m_unreadableFile = true;
            setError(QStringLiteral("主题文件格式无效：") + error.errorString());
            return;
        }
        const QJsonObject root = document.object();
        const int version = root.value(QStringLiteral("schemaVersion")).toInt(-1);
        if (version != 1 && version != 2) {
            m_unreadableFile = true;
            setError(QStringLiteral("不支持的主题文件版本"));
            return;
        }
        m_config = normalized(root.toVariantMap());
        if (version == 1) {
            m_dirty = true;
            flush();
        }
        return;
    }
    if (!migrateLegacy)
        return;

    QSettings legacy;
    legacy.beginGroup(QStringLiteral("Theme"));
    const bool hasLegacy = legacy.contains(QStringLiteral("styleId"))
        || legacy.contains(QStringLiteral("themeId"))
        || legacy.contains(QStringLiteral("customColorsJson"));
    if (!hasLegacy)
        return;
    QVariantMap migrated = defaults();
    migrated.insert(QStringLiteral("schemaVersion"), 1);
    migrated.insert(QStringLiteral("styleId"), legacy.value(QStringLiteral("styleId")));
    migrated.insert(QStringLiteral("themeId"), legacy.value(QStringLiteral("themeId")));
    const QJsonDocument colors = QJsonDocument::fromJson(
        legacy.value(QStringLiteral("customColorsJson")).toString().toUtf8());
    if (colors.isObject()) {
        QVariantMap scope = migrated.value(QStringLiteral("designKit")).toMap();
        scope.insert(QStringLiteral("colors"), colors.object().toVariantMap());
        migrated.insert(QStringLiteral("designKit"), scope);
    }
    legacy.endGroup();
    m_config = normalized(migrated);
    m_dirty = true;
    flush();
}

void ThemeStore::scheduleSave()
{
    m_dirty = true;
    emit configChanged();
    m_saveTimer.start();
}

bool ThemeStore::setCornerRadius(int value)
{
    if (value < 0 || value > 32)
        return false;
    if (m_config.value(QStringLiteral("cornerRadius")) == value)
        return true;
    m_config.insert(QStringLiteral("cornerRadius"), value);
    scheduleSave();
    return true;
}

bool ThemeStore::setThemeId(const QString &value)
{
    if (value != QLatin1String("dark") && value != QLatin1String("light"))
        return false;
    if (m_config.value(QStringLiteral("themeId")) == value)
        return true;
    m_config.insert(QStringLiteral("themeId"), value);
    scheduleSave();
    return true;
}

bool ThemeStore::setColor(const QString &scopeName, const QString &name, const QString &value)
{
    if (!keysFor(scopeName, true).contains(name) || !validColor(value))
        return false;
    QVariantMap scope = m_config.value(scopeName).toMap();
    QVariantMap colors = scope.value(QStringLiteral("colors")).toMap();
    const QString color = value.toLower();
    if (colors.value(name) == color)
        return true;
    colors.insert(name, color);
    scope.insert(QStringLiteral("colors"), colors);
    m_config.insert(scopeName, scope);
    scheduleSave();
    return true;
}

bool ThemeStore::setMetric(const QString &scopeName, const QString &name, int value)
{
    if (!keysFor(scopeName, false).contains(name) || !validMetric(name, value))
        return false;
    QVariantMap scope = m_config.value(scopeName).toMap();
    QVariantMap metrics = scope.value(QStringLiteral("metrics")).toMap();
    if (metrics.value(name) == value)
        return true;
    metrics.insert(name, value);
    scope.insert(QStringLiteral("metrics"), metrics);
    m_config.insert(scopeName, scope);
    scheduleSave();
    return true;
}

void ThemeStore::resetColors()
{
    bool changed = false;
    for (const QString scopeName : {QStringLiteral("designKit"), QStringLiteral("app")}) {
        QVariantMap scope = m_config.value(scopeName).toMap();
        if (!scope.value(QStringLiteral("colors")).toMap().isEmpty()) {
            scope.insert(QStringLiteral("colors"), QVariantMap{});
            m_config.insert(scopeName, scope);
            changed = true;
        }
    }
    if (changed)
        scheduleSave();
}

void ThemeStore::resetOverrides()
{
    const QVariantMap original = m_config;
    m_config.insert(QStringLiteral("designKit"), emptyScope());
    m_config.insert(QStringLiteral("app"), emptyScope());
    if (m_config != original)
        scheduleSave();
}

bool ThemeStore::flush()
{
    if (!m_dirty)
        return true;
    m_saveTimer.stop();
    if (m_unreadableFile)
        return false;
    if (!QDir().mkpath(QFileInfo(m_filePath).absolutePath())) {
        setError(QStringLiteral("无法创建主题配置目录"));
        return false;
    }
    QSaveFile file(m_filePath);
    if (!file.open(QIODevice::WriteOnly)) {
        setError(QStringLiteral("无法保存主题文件：") + file.errorString());
        return false;
    }
    const QByteArray data = QJsonDocument::fromVariant(m_config).toJson(QJsonDocument::Indented);
    if (file.write(data) != data.size() || !file.commit()) {
        setError(QStringLiteral("无法提交主题文件：") + file.errorString());
        return false;
    }
    m_dirty = false;
    setError({});
    return true;
}
