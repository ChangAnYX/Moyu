import QtQuick

import DesignKit as DK

ListView {
    id: root
    clip: true
    spacing: 3
    delegate: Item {
        required property var record
        width: root.width
        height: Math.max(38, leftText.implicitHeight + 18, rightText.implicitHeight + 18)
        Row {
            anchors.fill: parent
            spacing: 8
            Rectangle {
                width: (parent.width - 8) / 2
                height: parent.height
                radius: AppTheme.panelRadius
                color: record.leftKind === "removed" ? AppTheme.dangerSurface : AppTheme.inputBackground
                Text {
                    id: leftText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 9
                    text: record.left || " "
                    color: record.leftKind === "removed" ? AppTheme.dangerText : AppTheme.muted
                    font.pixelSize: AppTheme.scaledFont(11)
                    wrapMode: Text.Wrap
                }
            }
            Rectangle {
                width: (parent.width - 8) / 2
                height: parent.height
                radius: AppTheme.panelRadius
                color: record.rightKind === "added" ? AppTheme.successSurface : AppTheme.inputBackground
                Text {
                    id: rightText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 9
                    text: record.right || " "
                    color: record.rightKind === "added" ? AppTheme.mint : AppTheme.muted
                    font.pixelSize: AppTheme.scaledFont(11)
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
