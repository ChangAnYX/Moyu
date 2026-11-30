pragma Singleton

import QtQuick

QtObject {
    id: theme
    property string styleId: "soft"
    property string themeId: "dark"
    property var colorOverrides: ({})
    property var metricOverrides: ({})
    readonly property bool isSharp: styleId === "sharp"
    readonly property bool isLight: themeId === "light"

    function colorToken(name, darkValue, lightValue) {
        if (colorOverrides[name] !== undefined)
            return colorOverrides[name]
        return isLight ? lightValue : darkValue
    }

    function metricToken(name, softValue, sharpValue) {
        if (metricOverrides[name] !== undefined)
            return metricOverrides[name]
        return isSharp ? sharpValue : softValue
    }

    readonly property color background: colorToken("background", "#141619", "#e8edf5")
    readonly property color topbar: colorToken("topbar", "#17191c", "#e8edf5")
    readonly property color panel: colorToken("panel", "#25282c", "#f5f8fc")
    readonly property color panelRaised: colorToken("panelRaised", "#2d3137", "#edf2f9")
    readonly property color panelHover: colorToken("panelHover", "#363b42", "#dce6f3")
    readonly property color border: colorToken("border", "#41464d", "#cbd5e1")
    readonly property color borderStrong: colorToken("borderStrong", "#5a626d", "#aab9cc")
    readonly property color text: colorToken("text", "#e9eef5", "#17243b")
    readonly property color muted: colorToken("muted", "#a9b5c4", "#53657b")
    readonly property color dim: colorToken("dim", "#8290a0", "#6b7a8f")
    readonly property color blue: colorToken("blue", "#a7c7f5", "#1f4278")
    readonly property color blueStrong: colorOverrides.blue && !colorOverrides.blueStrong
                                         ? (isLight ? Qt.darker(blue, 1.18) : Qt.lighter(blue, 1.12))
                                         : colorToken("blueStrong", "#bdd8ff", "#173864")
    readonly property color blueWash: colorToken("blueWash", "#293b50", "#d8e7fa")
    readonly property color mint: colorToken("mint", "#83dbb2", "#198261")
    readonly property color amber: colorToken("amber", "#f1bd68", "#ae7319")
    readonly property color violet: colorToken("violet", "#b39bff", "#7055b2")
    readonly property color danger: colorToken("danger", "#c42b34", "#bd3340")
    readonly property color accentText: colorToken("accentText", "#a7c7f5", "#224e88")
    readonly property color inputBackground: colorToken("inputBackground", "#202328", "#f9fbfe")
    readonly property color sidebar: colorToken("sidebar", "#17191c", "#e8edf5")
    readonly property color selection: colorToken("selection", "#2b4057", "#dce9f9")
    readonly property color selectionBorder: colorToken("selectionBorder", "#638ab6", "#a5bfe1")
    readonly property color segmentedSurface: colorToken("segmentedSurface", panelRaised, panelHover)
    readonly property color segmentedSelected: colorToken("segmentedSelected", background, panel)
    readonly property color segmentedHover: colorToken("segmentedHover", panelHover, panelRaised)
    readonly property color buttonActiveSurface: colorToken("buttonActiveSurface", "#354c50", "#dcefeb")
    readonly property color buttonActiveBorder: colorToken("buttonActiveBorder", "#8db4b6", "#84b9b2")
    readonly property color buttonActiveText: colorToken("buttonActiveText", "#e8f4ef", "#21564f")
    readonly property color buttonSourceLinkSurface: colorToken("buttonSourceLinkSurface", "#2b4252", "#e5f0f7")
    readonly property color buttonSourceLinkBorder: colorToken("buttonSourceLinkBorder", "#52748d", "#a4c4d5")
    readonly property color buttonSourceLinkHoverBorder: colorToken("buttonSourceLinkHoverBorder", "#8dc0d7", "#588faa")
    readonly property color buttonSourceLinkText: colorToken("buttonSourceLinkText", "#a9d8ed", "#2c627a")
    readonly property color dangerSurface: colorToken("dangerSurface", "#403036", "#fae6e9")
    readonly property color dangerText: colorToken("dangerText", "#ffb7bc", "#a51f2e")
    readonly property color successSurface: colorToken("successSurface", "#28413b", "#def4e9")
    readonly property color scrim: colorToken("scrim", "#99080b10", "#99080b10")
    readonly property color scrimSoft: colorToken("scrimSoft", "#7005080c", "#7005080c")
    readonly property color scrimModeless: colorToken("scrimModeless", "#20000000", "#20000000")
    readonly property color primaryText: colorToken("primaryText", "#122238", "#ffffff")

    readonly property int radius: metricToken("radius", 8, 3)
    readonly property int controlRadius: metricToken("controlRadius", 8, 3)
    readonly property int segmentedRadius: metricToken("segmentedRadius", 8, 3)
    readonly property int sidebarItemRadius: metricToken("sidebarItemRadius", 9, 3)
    readonly property int checkBoxRadius: metricToken("checkBoxRadius", 4, 2)
    readonly property int buttonSourceLinkRadius: metricToken("buttonSourceLinkRadius", 3, 3)
    readonly property int popupRadius: metricToken("popupRadius", 12, 3)
    readonly property int badgeRadius: metricToken("badgeRadius", 12, 3)
    readonly property int avatarRadius: metricToken("avatarRadius", 12, 4)
    readonly property int dotRadius: metricToken("dotRadius", 4, 4)
    readonly property int lineRadius: metricToken("lineRadius", 1, 1)
    readonly property int hairlineGap: metricToken("hairlineGap", 1, 1)
    readonly property int microSpacing: metricToken("microSpacing", 4, 3)
    readonly property int controlSpacing: metricToken("controlSpacing", 8, 6)
    readonly property int sectionSpacing: metricToken("sectionSpacing", 12, 10)
    readonly property int panelPadding: metricToken("panelPadding", 16, 12)
    readonly property int pageMargin: metricToken("pageMargin", panelPadding, panelPadding)
    readonly property int pageSpacing: metricToken("pageSpacing", sectionSpacing, sectionSpacing)
    readonly property int pageHeaderHeight: metricToken("pageHeaderHeight", 72, 72)
    readonly property int pageHeaderSpacing: metricToken("pageHeaderSpacing", 4, 4)
    readonly property int buttonHeight: metricToken("buttonHeight", 35, 32)
    readonly property int compactButtonHeight: metricToken("compactButtonHeight", 28, 26)
    readonly property int menuItemHeight: metricToken("menuItemHeight", 33, 29)
    readonly property int scrollbarWidth: metricToken("scrollbarWidth", 11, 9)
    readonly property int motionFast: metricToken("motionFast", 100, 100)
    readonly property int motionNormal: metricToken("motionNormal", 160, 160)
    readonly property int motionSlow: metricToken("motionSlow", 280, 280)
    readonly property int fontScalePercent: metricToken("fontScalePercent", 100, 100)
    function scaledFont(size) { return Math.max(8, Math.round(size * fontScalePercent / 100)) }
}
