import QtQuick
import QtQuick.Layouts

Item {
    id: root

    default property alias expandedContent: expandedHeader.data

    // 传入一个可滑动组件，例如 ScrollView 的 contentItem。
    property var scrollTarget: null
    property string compactTitle: ""
    property color compactContentColor: Theme.neutralText
    property color separatorColor: Theme.neutralBorder
    property int compactTitlePixelSize: 14
    property real collapseThreshold: 64
    property real expandThreshold: 8
    property bool collapsed: false

    readonly property real scrollY: scrollTarget ? scrollTarget.contentY : 0
    readonly property real scrollMax: scrollTarget
        ? Math.max(0, scrollTarget.contentHeight - scrollTarget.height) : 0
    readonly property real expandedHeight: expandedHeader.implicitHeight
    readonly property real compactHeight: compactLabel.implicitHeight + 8
    readonly property real heightSaved: Math.max(0, expandedHeight - compactHeight)
    property real animatedHeight: collapsed ? compactHeight : expandedHeight

    Layout.fillWidth: true
    Layout.preferredHeight: animatedHeight
    implicitHeight: animatedHeight
    clip: true

    function updateCollapse() {
        if (scrollY <= expandThreshold)
            collapsed = false
        else if (!collapsed && scrollY >= collapseThreshold
                 && scrollMax > heightSaved + expandThreshold)
            collapsed = true
    }

    function syncToScroll() {
        const requiredRange = expandThreshold + (collapsed ? 0 : heightSaved)
        collapsed = scrollY >= collapseThreshold && scrollMax > requiredRange
    }

    onScrollYChanged: updateCollapse()
    onScrollMaxChanged: updateCollapse()
    onScrollTargetChanged: Qt.callLater(() => root.syncToScroll())

    Behavior on animatedHeight {
        NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        id: expandedHeader
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: implicitHeight
        spacing: 0
        opacity: root.collapsed ? 0 : 1
        enabled: !root.collapsed
        Behavior on opacity { NumberAnimation { duration: Theme.motionSlow } }
    }

    Text {
        id: compactLabel
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 2
        text: root.compactTitle
        color: root.compactContentColor
        font.pixelSize: root.compactTitlePixelSize
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        opacity: root.collapsed ? 1 : 0
        visible: opacity > 0

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.bottom
            anchors.topMargin: 3
            height: 1
            color: root.separatorColor
        }
        Behavior on opacity { NumberAnimation { duration: Theme.motionSlow } }
    }
}
