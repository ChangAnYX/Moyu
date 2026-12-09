pragma Singleton

import QtQuick
import DesignKit as DK

QtObject {
    id: root

    // 当前完整主题配置。
    readonly property var config: ThemeStore.config
    // 当前主题标识，约定为 dark 或 light。
    readonly property string themeId: config.themeId
    // 当前是否使用浅色主题。
    readonly property bool isLight: themeId === "light"
    // 当前主题配置文件路径。
    readonly property string filePath: ThemeStore.filePath
    // ThemeStore 最近一次错误信息。
    readonly property string error: ThemeStore.error
    // DesignKit 颜色覆盖值。
    readonly property var designColors: config.designKit.colors
    // DesignKit 尺寸覆盖值。
    readonly property var designMetrics: config.designKit.metrics
    // 应用颜色覆盖值。
    readonly property var appColors: config.app.colors
    // 应用尺寸覆盖值。
    readonly property var appMetrics: config.app.metrics

    // 将当前配置同步到 DesignKit。
    function apply() {
        const current = ThemeStore.config
        DK.Theme.themeId = current.themeId
        DK.Theme.colorOverrides = current.designKit.colors
        DK.Theme.metricOverrides = current.designKit.metrics
    }

    // 切换主题。
    function setThemeId(value) { return ThemeStore.setThemeId(value) }
    // 修改 DesignKit 颜色。
    function setDesignColor(name, value) { return ThemeStore.setColor("designKit", name, value) }
    // 修改 DesignKit 尺寸。
    function setDesignMetric(name, value) { return ThemeStore.setMetric("designKit", name, value) }
    // 修改应用颜色。
    function setAppColor(name, value) { return ThemeStore.setColor("app", name, value) }
    // 修改应用尺寸。
    function setAppMetric(name, value) { return ThemeStore.setMetric("app", name, value) }
    // 重置颜色覆盖。
    function resetColors() { ThemeStore.resetColors() }
    // 重置所有覆盖。
    function resetOverrides() { ThemeStore.resetOverrides() }

    // 读取颜色 token，用户覆盖值优先。
    function colorToken(name, darkValue, lightValue) {
        return appColors[name] !== undefined ? appColors[name] : (isLight ? lightValue : darkValue)
    }

    // 读取尺寸 token，用户覆盖值优先。
    function metricToken(name, defaultValue) {
        return appMetrics[name] !== undefined ? appMetrics[name] : defaultValue
    }

    // 全局字号缩放百分比。
    readonly property int fontScalePercent: metricToken("fontScalePercent", 100)
    // 应用全局缩放并保证字号不小于 8px。
    function scaledFont(size) { return Math.max(8, Math.round(size * fontScalePercent / 100)) }

    // 页面最底层背景色。
    readonly property color surface: colorToken("surface", "#121212", "#f8fafc")
    // 最低层容器色，用于顶栏和侧栏。
    readonly property color surfaceContainerLowest: colorToken("surfaceContainerLowest", "#121212", "#f8fafc")
    // 低层容器色，用于大型 Panel。
    readonly property color surfaceContainerLow: colorToken("surfaceContainerLow", "#202020", "#f1f5f9")
    // 标准容器色，用于输入框和普通卡片。
    readonly property color surfaceContainer: colorToken("surfaceContainer", "#2b2b2b", "#e8eef5")
    // 高层容器色，用于悬停项和嵌套卡片。
    readonly property color surfaceContainerHigh: colorToken("surfaceContainerHigh", "#2b2b2b", "#dde6f0")
    // 最高层容器色，用于菜单和浮层。
    readonly property color surfaceContainerHighest: colorToken("surfaceContainerHighest", "#353535", "#d2dde9")
    // 完全透明色。
    readonly property color transparent: "transparent"

    // 一级文字颜色，用于标题和正文。
    readonly property color textPrimary: colorToken("textPrimary", "#f2f2f2", "#172033")
    // 二级文字颜色，用于说明和标签。
    readonly property color textSecondary: colorToken("textSecondary", "#b8b8b8", "#526174")
    // 三级文字颜色，用于占位符和弱提示。
    readonly property color textTertiary: colorToken("textTertiary", "#858585", "#738196")
    // 禁用文字颜色。
    readonly property color textDisabled: colorToken("textDisabled", "#5f5f5f", "#9aa6b5")
    // 强调色背景上的文字颜色。
    readonly property color textOnAccent: colorToken("textOnAccent", "#10213a", "#ffffff")
    // 深色语义背景上的高对比文字颜色。
    readonly property color textOnColor: colorToken("textOnColor", "#ffffff", "#ffffff")

    // 普通控件轮廓色。
    readonly property color outline: colorToken("outline", "#5b626b", "#9aa9ba")
    // 弱轮廓和分隔线颜色。
    readonly property color outlineVariant: colorToken("outlineVariant", "#383d43", "#cbd5e1")
    // Panel 默认边框宽度。
    readonly property real panelBorderWidth: metricToken("panelBorderWidth", 1)
    // 普通控件边框宽度。
    readonly property real controlBorderWidth: metricToken("controlBorderWidth", 1)
    // 焦点边框宽度。
    readonly property real focusBorderWidth: metricToken("focusBorderWidth", 2)
    // 分隔线宽度。
    readonly property real dividerWidth: metricToken("dividerWidth", 1)

    // 主强调色。
    readonly property color accent: colorToken("accent", "#a7c7f5", "#1f4278")
    // 主强调色悬停状态。
    readonly property color accentHover: colorToken("accentHover", "#bad5fa", "#2c568f")
    // 主强调色按下状态。
    readonly property color accentPressed: colorToken("accentPressed", "#88aee0", "#193760")
    // 低强调主色容器。
    readonly property color accentContainer: colorToken("accentContainer", "#293b50", "#d8e7fa")
    // 成功状态前景色。
    readonly property color success: colorToken("success", "#83dbb2", "#198261")
    // 成功状态容器色。
    readonly property color successContainer: colorToken("successContainer", "#28413b", "#def4e9")
    // 警告状态前景色。
    readonly property color warning: colorToken("warning", "#f1bd68", "#ae7319")
    // 警告状态容器色。
    readonly property color warningContainer: colorToken("warningContainer", "#49391f", "#fff0cf")
    // 错误状态前景色。
    readonly property color errorColor: colorToken("errorColor", "#ffb4ab", "#ba1a1a")
    // 错误状态容器色。
    readonly property color errorContainer: colorToken("errorContainer", "#403036", "#ffdad6")
    // 次级装饰色。
    readonly property color secondaryAccent: colorToken("secondaryAccent", "#b39bff", "#7055b2")

    // 蓝色数据系列前景色。
    readonly property color dataBlue: colorToken("dataBlue", "#c0eaff", "#24597a")
    // 蓝色数据系列容器色。
    readonly property color dataBlueContainer: colorToken("dataBlueContainer", "#315a70", "#d5ecfa")
    // 绿色数据系列前景色。
    readonly property color dataGreen: colorToken("dataGreen", "#c3f1df", "#23624f")
    // 绿色数据系列容器色。
    readonly property color dataGreenContainer: colorToken("dataGreenContainer", "#2d625b", "#d8f2e8")
    // 橙色数据系列前景色。
    readonly property color dataOrange: colorToken("dataOrange", "#ffe1aa", "#7a5420")
    // 橙色数据系列容器色。
    readonly property color dataOrangeContainer: colorToken("dataOrangeContainer", "#6b5538", "#f8e7c8")
    // 玫红数据系列前景色。
    readonly property color dataRose: colorToken("dataRose", "#ffd2e1", "#7b4058")
    // 玫红数据系列容器色。
    readonly property color dataRoseContainer: colorToken("dataRoseContainer", "#70505e", "#f5dce5")
    // 青色数据系列前景色。
    readonly property color dataTeal: colorToken("dataTeal", "#a9d6d2", "#2f6764")
    // 青色数据系列容器色。
    readonly property color dataTealContainer: colorToken("dataTealContainer", "#354b4a", "#d8ecea")

    // 模态遮罩色。
    readonly property color scrim: colorToken("scrim", "#99000000", "#99000000")
    // 弱遮罩色。
    readonly property color scrimSoft: colorToken("scrimSoft", "#33000000", "#33000000")

    // 展示级字号。
    readonly property int fontSizeDisplay: scaledFont(metricToken("fontSizeDisplay", 32))
    // 大标题字号。
    readonly property int fontSizeHeadline: scaledFont(metricToken("fontSizeHeadline", 28))
    // 一级标题字号。
    readonly property int fontSizeTitle1: scaledFont(metricToken("fontSizeTitle1", 24))
    // 二级标题字号。
    readonly property int fontSizeTitle2: scaledFont(metricToken("fontSizeTitle2", 18))
    // 三级标题字号。
    readonly property int fontSizeTitle3: scaledFont(metricToken("fontSizeTitle3", 14))
    // 四级标题字号。
    readonly property int fontSizeTitle4: scaledFont(metricToken("fontSizeTitle4", 13))
    // 大正文字号。
    readonly property int fontSizeBodyLarge: scaledFont(metricToken("fontSizeBodyLarge", 14))
    // 标准正文字号。
    readonly property int fontSizeBody: scaledFont(metricToken("fontSizeBody", 12))
    // 小正文字号。
    readonly property int fontSizeBodySmall: scaledFont(metricToken("fontSizeBodySmall", 11))
    // 标签字号。
    readonly property int fontSizeLabel: scaledFont(metricToken("fontSizeLabel", 11))
    // 说明字号。
    readonly property int fontSizeCaption: scaledFont(metricToken("fontSizeCaption", 10))
    // 最小辅助字号。
    readonly property int fontSizeMicro: scaledFont(metricToken("fontSizeMicro", 9))
    // 标签标准字距。
    readonly property real labelLetterSpacing: metricToken("labelLetterSpacing", 1)
    // 眉题宽字距。
    readonly property real eyebrowLetterSpacing: metricToken("eyebrowLetterSpacing", 1.5)
    // 紧凑文本行高。
    readonly property real lineHeightTight: metricToken("lineHeightTight", 1.2)
    // 标准文本行高。
    readonly property real lineHeightNormal: metricToken("lineHeightNormal", 1.4)
    // 宽松文本行高。
    readonly property real lineHeightRelaxed: metricToken("lineHeightRelaxed", 1.5)

    // 无圆角。
    readonly property int radiusNone: metricToken("radiusNone", 0)
    // 极小圆角。
    readonly property int radiusXs: metricToken("radiusXs", 2)
    // 小圆角。
    readonly property int radiusSm: metricToken("radiusSm", 4)
    // 普通控件圆角。
    readonly property int controlRadius: metricToken("controlRadius", 6)
    // Panel 圆角。
    readonly property int panelRadius: metricToken("panelRadius", 8)
    // 浮层圆角。
    readonly property int overlayRadius: metricToken("overlayRadius", 10)

    // 无间距。
    readonly property int spacingNone: metricToken("spacingNone", 0)
    // 极小间距。
    readonly property int spacingXs: metricToken("spacingXs", 4)
    // 小间距。
    readonly property int spacingSm: metricToken("spacingSm", 8)
    // 标准间距。
    readonly property int spacingMd: metricToken("spacingMd", 12)
    // 大间距。
    readonly property int spacingLg: metricToken("spacingLg", 16)
    // 超大间距。
    readonly property int spacingXl: metricToken("spacingXl", 24)

    // 微型图标尺寸。
    readonly property int iconSizeXs: metricToken("iconSizeXs", 12)
    // 小图标尺寸。
    readonly property int iconSizeSm: metricToken("iconSizeSm", 16)
    // 中图标尺寸。
    readonly property int iconSizeMd: metricToken("iconSizeMd", 20)
    // 大图标尺寸。
    readonly property int iconSizeLg: metricToken("iconSizeLg", 28)

    // 快速动效时长。
    readonly property int motionFast: metricToken("motionFast", 100)
    // 常规动效时长。
    readonly property int motionNormal: metricToken("motionNormal", 160)
    // 慢速动效时长。
    readonly property int motionSlow: metricToken("motionSlow", 280)


    // 初始化时同步 DesignKit。
    Component.onCompleted: apply()
    // 配置变化时同步 DesignKit。
    onConfigChanged: apply()
}
