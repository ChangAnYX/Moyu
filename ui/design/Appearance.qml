pragma Singleton

import QtQuick
import QtCore

QtObject {
    id: appearance

    property Settings preferences: Settings {
        id: savedAppearance
        category: "Appearance"
        property string styleId: "soft"
        property string themeId: "dark"
        property string customColorsJson: "{}"
    }

    property alias styleId: savedAppearance.styleId
    property alias themeId: savedAppearance.themeId
    readonly property bool isSharp: styleId === "sharp"
    readonly property bool isLight: themeId === "light"
    readonly property var customColors: {
        try {
            return JSON.parse(savedAppearance.customColorsJson)
        } catch (error) {
            return ({})
        }
    }

    function colorToken(name, darkValue, lightValue) {
        if (themeId === "custom" && customColors[name])
            return customColors[name]
        return isLight ? lightValue : darkValue
    }

    function setCustomColor(name, value) {
        if (!/^#[0-9a-fA-F]{6}$/.test(value))
            return false
        const updated = Object.assign({}, customColors)
        updated[name] = value
        savedAppearance.customColorsJson = JSON.stringify(updated)
        return true
    }

    function resetCustomColors() {
        savedAppearance.customColorsJson = "{}"
    }

    readonly property color background: colorToken("background", "#1b1e23", "#f4f6f8")
    readonly property color topbar: colorToken("topbar", "#20242a", "#e9eef2")
    readonly property color panel: colorToken("panel", "#262b32", "#ffffff")
    readonly property color panelRaised: colorToken("panelRaised", "#2d333c", "#e5ebf1")
    readonly property color panelHover: colorToken("panelHover", "#343c47", "#dbe5ee")
    readonly property color border: colorToken("border", "#3a424d", "#cad3dc")
    readonly property color borderStrong: colorToken("borderStrong", "#465260", "#a8b6c4")
    readonly property color text: colorToken("text", "#edf2f7", "#17212b")
    readonly property color muted: colorToken("muted", "#aab5c2", "#4f6172")
    readonly property color dim: colorToken("dim", "#788493", "#6e7c89")
    readonly property color blue: colorToken("blue", "#53a6ff", "#2077cf")
    readonly property color blueStrong: themeId === "custom" && customColors.blue
                                         && !customColors.blueStrong
                                         ? Qt.darker(blue, 1.18)
                                         : colorToken("blueStrong", "#2684e8", "#125ca9")
    readonly property color blueWash: colorToken("blueWash", "#26394d", "#dcebf9")
    readonly property color mint: colorToken("mint", "#83dbb2", "#198261")
    readonly property color amber: colorToken("amber", "#f1bd68", "#ae7319")
    readonly property color violet: colorToken("violet", "#b39bff", "#7055b2")
    readonly property color danger: colorToken("danger", "#c42b34", "#bd3340")
    readonly property color accentText: colorToken("accentText", "#a9d1ff", "#1769b5")
    readonly property color inputBackground: colorToken("inputBackground", "#20252c", "#f7f9fb")
    readonly property color sidebar: colorToken("sidebar", "#22272e", "#e9eef2")
    readonly property color selection: colorToken("selection", "#2d4054", "#dcebf9")
    readonly property color selectionBorder: colorToken("selectionBorder", "#486784", "#8eb5da")
    readonly property color dangerSurface: colorToken("dangerSurface", "#403036", "#fae6e9")
    readonly property color dangerText: colorToken("dangerText", "#ffb7bc", "#a51f2e")
    readonly property color successSurface: colorToken("successSurface", "#28413b", "#def4e9")
    readonly property color scrim: "#99080b10"
    readonly property color scrimSoft: "#7005080c"
    readonly property color primaryText: isLight ? "#ffffff" : "#07131f"

    readonly property int radius: isSharp ? 3 : 8
    readonly property int controlRadius: isSharp ? 3 : 8
    readonly property int popupRadius: isSharp ? 3 : 12
    readonly property int badgeRadius: isSharp ? 3 : 12
    readonly property int avatarRadius: isSharp ? 4 : 12
    readonly property int dotRadius: 4
    readonly property int lineRadius: 1
    readonly property int hairlineGap: 1
    readonly property int microSpacing: isSharp ? 3 : 4
    readonly property int controlSpacing: isSharp ? 6 : 8
    readonly property int sectionSpacing: isSharp ? 10 : 12
    readonly property int panelPadding: isSharp ? 12 : 16
    readonly property int pageMargin: panelPadding
    readonly property int pageSpacing: sectionSpacing
    readonly property int pageHeaderHeight: 72
    readonly property int pageHeaderSpacing: 4
    readonly property int buttonHeight: isSharp ? 32 : 35
    readonly property int menuItemHeight: isSharp ? 29 : 33
    readonly property int scrollbarWidth: isSharp ? 9 : 11
}
