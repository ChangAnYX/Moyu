pragma Singleton

import QtQuick

QtObject {
    property string themeId: "dark"
    property var colorOverrides: ({})
    property var metricOverrides: ({})

    readonly property bool isLight: themeId === "light"

    function colorToken(name, darkValue, lightValue) {
        return colorOverrides[name] !== undefined ? colorOverrides[name] : (isLight ? lightValue : darkValue)
    }

    function metricToken(name, defaultValue) {
        return metricOverrides[name] !== undefined ? metricOverrides[name] : defaultValue
    }

    readonly property color neutralSurface: colorToken("neutralSurface", "#25282c", "#f5f8fc")              // 中性色的常态背景
    readonly property color neutralHover: colorToken("neutralHover", "#30353b", "#eaf0f7")                  // 中性色的鼠标经过背景
    readonly property color neutralPressed: colorToken("neutralPressed", "#383e45", "#dce6f2")              // 中性色的按下背景
    readonly property color neutralDisabled: colorToken("neutralDisabled", "#202327", "#eef1f5")            // 中性色的禁用背景
    readonly property color neutralBorder: colorToken("neutralBorder", "#41464d", "#cbd5e1")                // 中性色的边框
    readonly property color neutralText: colorToken("neutralText", "#e9eef5", "#17243b")                    // 中性色的主要文字
    readonly property color neutralTextMuted: colorToken("neutralTextMuted", "#a9b5c4", "#53657b")          // 中性色的次要文字
    readonly property color neutralTextDisabled: colorToken("neutralTextDisabled", "#707984", "#9aa9ba")    // 中性色的禁用文字

    readonly property color accentSurface: colorToken("accentSurface", "#a7c7f5", "#1f4278")            // 强调色的常态背景
    readonly property color accentHover: colorToken("accentHover", "#bad5fa", "#2c568f")                // 强调色的鼠标经过背景
    readonly property color accentPressed: colorToken("accentPressed", "#88aee0", "#193760")            // 强调色的按下背景
    readonly property color accentDisabled: colorToken("accentDisabled", "#66788c", "#a9bacd")          // 强调色的禁用背景
    readonly property color accentText: colorToken("accentText", "#122238", "#ffffff")                  // 强调色背景上的文字
    readonly property color accentTextDisabled: colorToken("accentTextDisabled", "#c2cbd6", "#eef1f5")  // 强调色禁用背景上的文字

    readonly property int panelRadius: metricToken("panelRadius", 8)        // 面板圆角
    readonly property int controlRadius: metricToken("controlRadius", 8)    // 小控件圆角

    readonly property int motionFast: metricToken("motionFast", 100)        // 快速动效时长，单位为毫秒
    readonly property int motionNormal: metricToken("motionNormal", 160)    // 常规动效时长，单位为毫秒
    readonly property int motionSlow: metricToken("motionSlow", 280)        // 慢速动效时长，单位为毫秒
}
