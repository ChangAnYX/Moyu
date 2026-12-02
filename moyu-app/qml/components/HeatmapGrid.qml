import QtQuick
import QtQuick.Templates as T

import DesignKit as DK

Flickable {
    id: root
    property var columns: []
    property var rows: []
    property string cornerText: ""
    property int rowHeadingWidth: 190
    property int columnWidth: 76
    property int headingHeight: 46
    property int rowHeight: 43
    property var columnTitle: column => String(column)
    property var columnSubtitle: column => ""
    property var rowTitle: row => String(row)
    property var valueFor: (row, column) => 0
    property var toneFor: row => DK.Theme.blueWash
    property var textToneFor: row => DK.Theme.text
    property var markedFor: (row, column) => false
    signal columnActivated(var column)

    clip: true
    contentWidth: grid.width
    contentHeight: grid.height
    boundsBehavior: Flickable.StopAtBounds
    T.ScrollBar.horizontal: DK.ScrollBar { policy: T.ScrollBar.AsNeeded }

    Column {
        id: grid
        width: Math.max(root.rowHeadingWidth + root.columns.length * root.columnWidth, root.width)
        height: root.headingHeight + root.rows.length * root.rowHeight
        Row {
            height: root.headingHeight
            Rectangle {
                width: root.rowHeadingWidth
                height: root.headingHeight
                color: DK.Theme.panel
                border.color: DK.Theme.border
                Text { anchors.centerIn: parent; text: root.cornerText; color: DK.Theme.muted; font.pixelSize: DK.Theme.scaledFont(11) }
            }
            Repeater {
                model: root.columns
                delegate: Rectangle {
                    id: heading
                    required property var modelData
                    width: root.columnWidth
                    height: root.headingHeight
                    color: DK.Theme.panelRaised
                    border.color: DK.Theme.border
                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.columnTitle(heading.modelData); color: DK.Theme.text; font.pixelSize: DK.Theme.scaledFont(12); font.bold: true }
                        Text { width: root.columnWidth - 8; text: root.columnSubtitle(heading.modelData); color: DK.Theme.muted; font.pixelSize: DK.Theme.scaledFont(9); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                    }
                    TapHandler { onTapped: root.columnActivated(heading.modelData) }
                }
            }
        }
        Repeater {
            model: root.rows
            delegate: Row {
                id: dataRow
                required property var modelData
                height: root.rowHeight
                Rectangle {
                    width: root.rowHeadingWidth
                    height: root.rowHeight
                    color: DK.Theme.panel
                    border.color: DK.Theme.border
                    Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: root.rowTitle(dataRow.modelData); color: DK.Theme.muted; font.pixelSize: DK.Theme.scaledFont(11) }
                }
                Repeater {
                    model: root.columns
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        readonly property var value: root.valueFor(dataRow.modelData, modelData)
                        width: root.columnWidth
                        height: root.rowHeight
                        color: value ? root.toneFor(dataRow.modelData) : DK.Theme.inputBackground
                        border.color: root.markedFor(dataRow.modelData, modelData) ? AppTheme.amber : DK.Theme.border
                        Text { anchors.centerIn: parent; text: cell.value || "·"; color: cell.value ? root.textToneFor(dataRow.modelData) : DK.Theme.dim; font.pixelSize: DK.Theme.scaledFont(11); font.bold: cell.value > 0 }
                        TapHandler { onTapped: root.columnActivated(cell.modelData) }
                    }
                }
            }
        }
    }
}
