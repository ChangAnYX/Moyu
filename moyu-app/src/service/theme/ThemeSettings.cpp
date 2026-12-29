#include "ThemeSettings.h"

#include "runtime/ParamRuntime.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMetaType>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QStringList>
#include <cmath>

namespace {
using Editor = ParamRuntime::Editor;
using Parameter = ParamRuntime::Parameter;

const QStringList &designColors()
{
    static const QStringList names = {
        QStringLiteral("neutralSurface"), QStringLiteral("neutralHover"),
        QStringLiteral("neutralPressed"), QStringLiteral("neutralDisabled"),
        QStringLiteral("neutralBorder"), QStringLiteral("neutralText"),
        QStringLiteral("neutralTextMuted"), QStringLiteral("neutralTextDisabled"),
        QStringLiteral("accentSurface"), QStringLiteral("accentHover"),
        QStringLiteral("accentPressed"), QStringLiteral("accentDisabled"),
        QStringLiteral("accentText"), QStringLiteral("accentTextDisabled")
    };
    return names;
}

const QStringList &designMetrics()
{
    static const QStringList names = {
        QStringLiteral("panelRadius"), QStringLiteral("controlRadius"),
        QStringLiteral("motionFast"), QStringLiteral("motionNormal"),
        QStringLiteral("motionSlow")
    };
    return names;
}

const QStringList &appColors()
{
    static const QStringList names = {
        QStringLiteral("panel"), QStringLiteral("panelRaised"),
        QStringLiteral("panelHover"), QStringLiteral("border"),
        QStringLiteral("borderStrong"), QStringLiteral("text"),
        QStringLiteral("muted"), QStringLiteral("dim"), QStringLiteral("blue"),
        QStringLiteral("blueWash"), QStringLiteral("inputBackground"),
        QStringLiteral("sidebar"), QStringLiteral("selectionBorder"),
        QStringLiteral("scrim"), QStringLiteral("scrimModeless"),
        QStringLiteral("primaryText"), QStringLiteral("background"),
        QStringLiteral("topbar"), QStringLiteral("mint"), QStringLiteral("amber"),
        QStringLiteral("violet"), QStringLiteral("danger"),
        QStringLiteral("selection"), QStringLiteral("dangerSurface"),
        QStringLiteral("dangerText"), QStringLiteral("successSurface"),
        QStringLiteral("scrimSoft"), QStringLiteral("timelineEventSurface"),
        QStringLiteral("timelineEventBorder"), QStringLiteral("timelineEventCaption"),
        QStringLiteral("relationshipTimelineSurface"),
        QStringLiteral("relationshipTimelineBorder"),
        QStringLiteral("relationshipTimelineSelected"),
        QStringLiteral("relationshipTimelineCaption"),
        QStringLiteral("accent"), QStringLiteral("accentContainer"),
        QStringLiteral("accentHover"), QStringLiteral("accentPressed"),
        QStringLiteral("dataBlue"), QStringLiteral("dataBlueContainer"),
        QStringLiteral("dataGreen"), QStringLiteral("dataGreenContainer"),
        QStringLiteral("dataOrange"), QStringLiteral("dataOrangeContainer"),
        QStringLiteral("dataRose"), QStringLiteral("dataRoseContainer"),
        QStringLiteral("dataTeal"), QStringLiteral("dataTealContainer"),
        QStringLiteral("errorColor"), QStringLiteral("errorContainer"),
        QStringLiteral("outline"), QStringLiteral("outlineVariant"),
        QStringLiteral("secondaryAccent"), QStringLiteral("success"),
        QStringLiteral("successContainer"), QStringLiteral("surface"),
        QStringLiteral("surfaceContainer"), QStringLiteral("surfaceContainerHigh"),
        QStringLiteral("surfaceContainerHighest"), QStringLiteral("surfaceContainerLow"),
        QStringLiteral("surfaceContainerLowest"), QStringLiteral("textDisabled"),
        QStringLiteral("textOnAccent"), QStringLiteral("textOnColor"),
        QStringLiteral("textPrimary"), QStringLiteral("textSecondary"),
        QStringLiteral("textTertiary"), QStringLiteral("warning"),
        QStringLiteral("warningContainer")
    };
    return names;
}

const QStringList &appMetrics()
{
    static const QStringList names = {
        QStringLiteral("panelPadding"), QStringLiteral("compactButtonHeight"),
        QStringLiteral("controlSpacing"), QStringLiteral("sectionSpacing"),
        QStringLiteral("pageMargin"), QStringLiteral("pageSpacing"),
        QStringLiteral("pageHeaderHeight"), QStringLiteral("pageHeaderSpacing"),
        QStringLiteral("timelineRowHeight"), QStringLiteral("timelinePointWidth"),
        QStringLiteral("fontScalePercent"),
        QStringLiteral("controlBorderWidth"), QStringLiteral("dividerWidth"),
        QStringLiteral("eyebrowLetterSpacing"), QStringLiteral("focusBorderWidth"),
        QStringLiteral("fontSizeBody"), QStringLiteral("fontSizeBodyLarge"),
        QStringLiteral("fontSizeBodySmall"), QStringLiteral("fontSizeCaption"),
        QStringLiteral("fontSizeDisplay"), QStringLiteral("fontSizeHeadline"),
        QStringLiteral("fontSizeLabel"), QStringLiteral("fontSizeMicro"),
        QStringLiteral("fontSizeTitle1"), QStringLiteral("fontSizeTitle2"),
        QStringLiteral("fontSizeTitle3"), QStringLiteral("fontSizeTitle4"),
        QStringLiteral("iconSizeLg"), QStringLiteral("iconSizeMd"),
        QStringLiteral("iconSizeSm"), QStringLiteral("iconSizeXs"),
        QStringLiteral("labelLetterSpacing"), QStringLiteral("lineHeightNormal"),
        QStringLiteral("lineHeightRelaxed"), QStringLiteral("lineHeightTight"),
        QStringLiteral("overlayRadius"), QStringLiteral("panelBorderWidth"),
        QStringLiteral("radiusNone"), QStringLiteral("radiusSm"),
        QStringLiteral("radiusXs"), QStringLiteral("spacingLg"),
        QStringLiteral("spacingMd"), QStringLiteral("spacingNone"),
        QStringLiteral("spacingSm"), QStringLiteral("spacingXl"),
        QStringLiteral("spacingXs")
    };
    return names;
}

bool validColor(const QVariant &value)
{
    static const QRegularExpression pattern(
        QStringLiteral("^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$"));
    return pattern.match(value.toString()).hasMatch();
}

bool validMetric(const QString &name, const QVariant &input)
{
    const int value = input.toInt();
    if (name == QLatin1String("fontScalePercent")) return value >= 75 && value <= 150;
    if (name == QLatin1String("timelinePointWidth")) return value >= 80 && value <= 500;
    if (name == QLatin1String("timelineRowHeight")
        || name == QLatin1String("pageHeaderHeight")) return value >= 40 && value <= 240;
    if (name == QLatin1String("compactButtonHeight")) return value >= 20 && value <= 80;
    if (name == QLatin1String("panelRadius") || name == QLatin1String("controlRadius"))
        return value >= 0 && value <= 32;
    if (name.startsWith(QLatin1String("motion"))) return value >= 0 && value <= 1000;
    return value >= 0 && value <= 200;
}

bool realMetric(const QString &name)
{
    return name == QLatin1String("eyebrowLetterSpacing")
        || name == QLatin1String("labelLetterSpacing")
        || name.startsWith(QLatin1String("lineHeight"));
}

bool validRealMetric(const QString &name, const QVariant &input)
{
    const double value = input.toDouble();
    if (!std::isfinite(value)) return false;
    return name.startsWith(QLatin1String("lineHeight"))
        ? value >= 0.5 && value <= 3.0 : value >= 0.0 && value <= 10.0;
}

bool registerColors(ParamRuntime &params, const QString &module, const QStringList &names)
{
    for (const QString &name : names) {
        Parameter parameter;
        parameter.valueType = QMetaType::fromType<QString>();
        parameter.validate = validColor;
        parameter.editor = Editor::Color;
        if (!params.registerSetting(module, name, parameter)) return false;
    }
    return true;
}

bool registerMetrics(ParamRuntime &params, const QString &module, const QStringList &names)
{
    for (const QString &name : names) {
        Parameter parameter;
        parameter.valueType = realMetric(name) ? QMetaType::fromType<double>()
                                               : QMetaType::fromType<int>();
        parameter.validate = [name](const QVariant &value) {
            return realMetric(name) ? validRealMetric(name, value) : validMetric(name, value);
        };
        if (!params.registerSetting(module, name, parameter)) return false;
    }
    return true;
}

bool importOverrides(ParamRuntime &params, const QString &module, const QVariantMap &values,
                     const QStringList &names)
{
    for (auto item = values.cbegin(); item != values.cend(); ++item) {
        if (!names.contains(item.key()) || params.hasStoredValue(module, item.key())) continue;
        // Ignore invalid values from the old theme file.
        const QVariant &value = item.value();
        if (module.endsWith(QLatin1String("colors"))) {
            if (value.metaType().id() != QMetaType::QString || !validColor(value)) continue;
            if (!params.setValue(module, item.key(), value.toString().toLower())) return false;
        } else {
            if (value.metaType().id() == QMetaType::Bool
                || value.metaType().id() == QMetaType::QString) continue;
            bool ok = false;
            const double number = value.toDouble(&ok);
            if (!ok || !std::isfinite(number) || number < 0 || number > 1000) continue;
            if (realMetric(item.key())) {
                if (!validRealMetric(item.key(), number)) continue;
                if (!params.setValue(module, item.key(), number)) return false;
            } else {
                if (std::trunc(number) != number
                    || !validMetric(item.key(), static_cast<int>(number))) continue;
                if (!params.setValue(module, item.key(), static_cast<int>(number))) return false;
            }
        }
    }
    return true;
}
}

bool ThemeSettings::registerParameters(ParamRuntime &params)
{
    Parameter themeId;
    themeId.defaultValue = QStringLiteral("dark");
    themeId.editor = Editor::Choice;
    themeId.label = QStringLiteral("配色主题");
    themeId.options = {QStringLiteral("dark"), QStringLiteral("light")};
    return params.registerSetting(QStringLiteral("theme"), QStringLiteral("themeId"), themeId)
        && registerColors(params, QStringLiteral("theme.designKit.colors"), designColors())
        && registerMetrics(params, QStringLiteral("theme.designKit.metrics"), designMetrics())
        && registerColors(params, QStringLiteral("theme.app.colors"), appColors())
        && registerMetrics(params, QStringLiteral("theme.app.metrics"), appMetrics())
        && params.registerModule(QStringLiteral("themeMigration"),
                                 {{QStringLiteral("legacyImported"), {false}}});
}


