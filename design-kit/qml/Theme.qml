pragma Singleton

import QtQuick

QtObject {
    id: theme
    property string themeId: "dark"
    property int radius: 8
    property var colorOverrides: ({})
    property var metricOverrides: ({})
    readonly property bool isLight: themeId === "light"

    function colorToken(name, darkValue, lightValue) {
        if (colorOverrides[name] !== undefined)
            return colorOverrides[name]
        return isLight ? lightValue : darkValue
    }

    function metricToken(name, defaultValue) {
        if (metricOverrides[name] !== undefined)
            return metricOverrides[name]
        return defaultValue
    }

    readonly property color panel: colorToken("panel", "#25282c", "#f5f8fc")
    readonly property color panelRaised: colorToken("panelRaised", "#2d3137", "#edf2f9")
    readonly property color panelHover: colorToken("panelHover", "#363b42", "#dce6f3")
    readonly property color border: colorToken("border", "#41464d", "#cbd5e1")
    readonly property color borderStrong: colorToken("borderStrong", "#5a626d", "#aab9cc")
    readonly property color text: colorToken("text", "#e9eef5", "#17243b")
    readonly property color muted: colorToken("muted", "#a9b5c4", "#53657b")
    readonly property color dim: colorToken("dim", "#8290a0", "#6b7a8f")
    readonly property color blue: colorToken("blue", "#a7c7f5", "#1f4278")
    readonly property color blueWash: colorToken("blueWash", "#293b50", "#d8e7fa")
    readonly property color inputBackground: colorToken("inputBackground", "#202328", "#f9fbfe")
    readonly property color sidebar: colorToken("sidebar", "#17191c", "#e8edf5")
    readonly property color selectionBorder: colorToken("selectionBorder", "#638ab6", "#a5bfe1")
    readonly property color scrim: colorToken("scrim", "#99080b10", "#99080b10")
    readonly property color scrimModeless: colorToken("scrimModeless", "#20000000", "#20000000")
    readonly property color primaryText: colorToken("primaryText", "#122238", "#ffffff")

    readonly property int panelPadding: metricToken("panelPadding", 16)
    readonly property int buttonHeight: metricToken("buttonHeight", 35)
    readonly property int compactButtonHeight: metricToken("compactButtonHeight", 28)
    readonly property int menuItemHeight: metricToken("menuItemHeight", 33)
    readonly property int scrollbarWidth: metricToken("scrollbarWidth", 11)
    readonly property int motionFast: metricToken("motionFast", 100)
    readonly property int motionNormal: metricToken("motionNormal", 160)
    readonly property int motionSlow: metricToken("motionSlow", 280)
    readonly property int fontScalePercent: metricToken("fontScalePercent", 100)
    function scaledFont(size) { return Math.max(8, Math.round(size * fontScalePercent / 100)) }
}
