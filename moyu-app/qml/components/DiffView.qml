import QtQuick

import DesignKit as DK

ListView {
    id: root
    clip: true
    spacing: AppTheme.spacingXs
    delegate: Item {
        required property var record
        width: root.width
        height: Math.max(36,
                         leftText.implicitHeight + AppTheme.spacingLg,
                         rightText.implicitHeight + AppTheme.spacingLg)
        Row {
            anchors.fill: parent
            spacing: AppTheme.spacingSm
            Rectangle {
                width: (parent.width - AppTheme.spacingSm) / 2
                height: parent.height
                radius: AppTheme.panelRadius
                color: record.leftKind === "removed" ? AppTheme.errorContainer : AppTheme.surfaceContainer
                Text {
                    id: leftText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: AppTheme.spacingSm
                    text: record.left || " "
                    color: record.leftKind === "removed" ? AppTheme.errorColor : AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBodySmall
                    wrapMode: Text.Wrap
                }
            }
            Rectangle {
                width: (parent.width - AppTheme.spacingSm) / 2
                height: parent.height
                radius: AppTheme.panelRadius
                color: record.rightKind === "added" ? AppTheme.successContainer : AppTheme.surfaceContainer
                Text {
                    id: rightText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: AppTheme.spacingSm
                    text: record.right || " "
                    color: record.rightKind === "added" ? AppTheme.success : AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBodySmall
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
