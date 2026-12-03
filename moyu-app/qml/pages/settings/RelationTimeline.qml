import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    property var events: []
    property string selectedEventId: ""
    property string timelineAnchor: "latest"
    signal pointSelected(string id)

    Layout.fillWidth: true
    Layout.preferredHeight: AppTheme.timelineRowHeight
    radius: 7
    color: AppTheme.relationshipTimelineSurface
    border.color: AppTheme.relationshipTimelineBorder
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 11
        spacing: 5
        RowLayout {
            Layout.fillWidth: true
            Text { text: qsTr("已确认的关系变化"); color: AppTheme.text; font.pixelSize: 11; font.bold: true }
            Text { text: qsTr("只按事件出现，不按每章占位"); color: AppTheme.muted; font.pixelSize: 10 }
        }
        ListView {
            id: eventTimeline
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: ListView.Horizontal
            spacing: 0
            clip: true
            model: [{ id: "start", title: "故事起点" }]
                   .concat(root.events).concat([{ id: "latest", title: "最新位置" }])
            delegate: Rectangle {
                id: timePoint
                required property var modelData
                width: AppTheme.timelinePointWidth
                height: eventTimeline.height
                color: root.selectedEventId === modelData.id
                       || (!root.selectedEventId && root.timelineAnchor === modelData.id) ? AppTheme.relationshipTimelineSelected : "transparent"
                DK.TimelineNode {
                    width: parent.width
                    height: 7
                    vertical: false
                    markerOffset: 13
                    markerDiameter: 7
                    trackCrossOffset: 0
                    trackTone: root.selectedEventId === modelData.id ? AppTheme.amber : AppTheme.borderStrong
                    filled: true
                    active: root.selectedEventId === modelData.id
                    tone: AppTheme.amber
                    markerBorderWidth: 0
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    anchors.topMargin: 13
                    spacing: 3
                    Text {
                        text: timePoint.modelData.chapterNumber ? "第 " + timePoint.modelData.chapterNumber + " 章" : ""
                        color: AppTheme.relationshipTimelineCaption; font.pixelSize: 9
                    }
                    Text {
                        Layout.fillWidth: true
                        text: timePoint.modelData.title
                        color: AppTheme.text; font.pixelSize: 10; font.bold: true
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pointSelected(timePoint.modelData.id)
                }
            }
        }
    }
}
