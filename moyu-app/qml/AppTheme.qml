pragma Singleton

import QtQuick
import DesignKit as DK

QtObject {
    id: root
    readonly property var config: ThemeStore.config
    readonly property int cornerRadius: config.cornerRadius
    readonly property string themeId: config.themeId
    readonly property string filePath: ThemeStore.filePath
    readonly property string error: ThemeStore.error
    readonly property var designColors: config.designKit.colors
    readonly property var designMetrics: config.designKit.metrics
    readonly property var appColors: config.app.colors
    readonly property var appMetrics: config.app.metrics
    readonly property bool isLight: themeId === "light"

    function apply() {
        const current = ThemeStore.config
        DK.Theme.radius = current.cornerRadius
        DK.Theme.themeId = current.themeId
        DK.Theme.colorOverrides = current.designKit.colors
        DK.Theme.metricOverrides = current.designKit.metrics
    }
    function setCornerRadius(value) { return ThemeStore.setCornerRadius(value) }
    function setThemeId(value) { return ThemeStore.setThemeId(value) }
    function setDesignColor(name, value) { return ThemeStore.setColor("designKit", name, value) }
    function setDesignMetric(name, value) { return ThemeStore.setMetric("designKit", name, value) }
    function setAppColor(name, value) { return ThemeStore.setColor("app", name, value) }
    function setAppMetric(name, value) { return ThemeStore.setMetric("app", name, value) }
    function resetColors() { ThemeStore.resetColors() }
    function resetOverrides() { ThemeStore.resetOverrides() }

    function colorToken(name, darkValue, lightValue) {
        return appColors[name] !== undefined ? appColors[name] : (isLight ? lightValue : darkValue)
    }
    function metricToken(name, defaultValue) {
        return appMetrics[name] !== undefined ? appMetrics[name] : defaultValue
    }

    readonly property color background: colorToken("background", "#141619", "#e8edf5")
    readonly property color topbar: colorToken("topbar", "#17191c", "#e8edf5")
    readonly property color mint: colorToken("mint", "#83dbb2", "#198261")
    readonly property color amber: colorToken("amber", "#f1bd68", "#ae7319")
    readonly property color violet: colorToken("violet", "#b39bff", "#7055b2")
    readonly property color danger: colorToken("danger", "#c42b34", "#bd3340")
    readonly property color selection: colorToken("selection", "#2b4057", "#dce9f9")
    readonly property color dangerSurface: colorToken("dangerSurface", "#403036", "#fae6e9")
    readonly property color dangerText: colorToken("dangerText", "#ffb7bc", "#a51f2e")
    readonly property color successSurface: colorToken("successSurface", "#28413b", "#def4e9")
    readonly property color scrimSoft: colorToken("scrimSoft", "#7005080c", "#7005080c")

    readonly property int panelPadding: metricToken("panelPadding", 16)
    readonly property int compactButtonHeight: metricToken("compactButtonHeight", 28)
    readonly property int controlSpacing: metricToken("controlSpacing", 8)
    readonly property int sectionSpacing: metricToken("sectionSpacing", 12)
    readonly property int pageMargin: metricToken("pageMargin", panelPadding)
    readonly property int pageSpacing: metricToken("pageSpacing", sectionSpacing)
    readonly property int pageHeaderHeight: metricToken("pageHeaderHeight", 72)
    readonly property int pageHeaderSpacing: metricToken("pageHeaderSpacing", 4)

    readonly property color timelineEventSurface: colorToken("timelineEventSurface", "#2b3844", "#e6edf3")
    readonly property color timelineEventBorder: colorToken("timelineEventBorder", "#455666", "#b8cbd8")
    readonly property color timelineEventCaption: colorToken("timelineEventCaption", "#9ac7de", "#315d78")
    readonly property color relationshipTimelineSurface: colorToken("relationshipTimelineSurface", "#263139", "#e3edee")
    readonly property color relationshipTimelineBorder: colorToken("relationshipTimelineBorder", "#405259", "#afc7c9")
    readonly property color relationshipTimelineSelected: colorToken("relationshipTimelineSelected", "#354039", "#d6eadc")
    readonly property color relationshipTimelineCaption: colorToken("relationshipTimelineCaption", "#a8c3c3", "#386265")
    readonly property int timelineRowHeight: metricToken("timelineRowHeight", 89)
    readonly property int timelinePointWidth: metricToken("timelinePointWidth", 165)

    Component.onCompleted: apply()
    onConfigChanged: apply()
}
