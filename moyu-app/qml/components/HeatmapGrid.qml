import QtQuick
import QtQuick.Templates as T

import DesignKit as DK

Flickable {
    id: root
    property var columns: []
    property var rows: []
    property string cornerText: ""
    property int rowHeadingWidth: 160
    property int columnWidth: 72
    property int headingHeight: 48
    property int rowHeight: 44
    property var columnTitle: column => String(column)
    property var columnSubtitle: column => ""
    property var rowTitle: row => String(row)
    property var valueFor: (row, column) => 0
    property var toneFor: row => AppTheme.accentContainer
    property var textToneFor: row => AppTheme.textPrimary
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
                color: AppTheme.surfaceContainerLow
                border.color: AppTheme.outlineVariant
                Text { anchors.centerIn: parent; text: root.cornerText; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
            }
            Repeater {
                model: root.columns
                delegate: Rectangle {
                    id: heading
                    required property var modelData
                    width: root.columnWidth
                    height: root.headingHeight
                    color: AppTheme.surfaceContainerHigh
                    border.color: AppTheme.outlineVariant
                    Column {
                        anchors.centerIn: parent
                        spacing: AppTheme.spacingXs
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.columnTitle(heading.modelData); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                        Text { width: root.columnWidth - AppTheme.spacingSm; text: root.columnSubtitle(heading.modelData); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeMicro; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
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
                    color: AppTheme.surfaceContainerLow
                    border.color: AppTheme.outlineVariant
                    Text { anchors.left: parent.left; anchors.leftMargin: AppTheme.spacingSm; anchors.verticalCenter: parent.verticalCenter; text: root.rowTitle(dataRow.modelData); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                }
                Repeater {
                    model: root.columns
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        readonly property var value: root.valueFor(dataRow.modelData, modelData)
                        width: root.columnWidth
                        height: root.rowHeight
                        color: value ? root.toneFor(dataRow.modelData) : AppTheme.surfaceContainer
                        border.color: root.markedFor(dataRow.modelData, modelData) ? AppTheme.warning : AppTheme.outlineVariant
                        Text { anchors.centerIn: parent; text: cell.value || "·"; color: cell.value ? root.textToneFor(dataRow.modelData) : AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: cell.value > 0 }
                        TapHandler { onTapped: root.columnActivated(cell.modelData) }
                    }
                }
            }
        }
    }
}
