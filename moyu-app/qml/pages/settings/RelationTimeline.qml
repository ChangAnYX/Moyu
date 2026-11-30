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
            Text { text: "已确认的关系变化"; color: DK.Theme.text; font.pixelSize: 11; font.bold: true }
            Text { text: "只按事件出现，不按每章占位"; color: DK.Theme.muted; font.pixelSize: 10 }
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
                DK.TimelineTrack {
                    anchors.top: parent.top
                    width: parent.width
                    height: 2
                    vertical: false
                    tone: root.selectedEventId === modelData.id ? DK.Theme.amber : DK.Theme.borderStrong
                }
                DK.TimelineMarker {
                    x: 13; y: 0; width: 7; height: 7; radius: 4
                    diameter: 7
                    filled: true
                    active: root.selectedEventId === modelData.id
                    tone: DK.Theme.amber
                    border.width: 0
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
                        color: DK.Theme.text; font.pixelSize: 10; font.bold: true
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
