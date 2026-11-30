pragma Singleton

import QtQuick
import DesignKit as DK

QtObject {
    id: root
    readonly property var config: ThemeStore.config
    readonly property string styleId: config.styleId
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
        DK.Theme.styleId = current.styleId
        DK.Theme.themeId = current.themeId
        DK.Theme.colorOverrides = current.designKit.colors
        DK.Theme.metricOverrides = current.designKit.metrics
    }
    function setStyleId(value) { return ThemeStore.setStyleId(value) }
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
