import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC

import DesignKit as DK

RowLayout {
    id: root
    property string label: ""
    property string value: "#000000"
    property string inputObjectName: ""
    signal colorCommitted(string color)
    spacing: AppTheme.spacingSm

    Text {
        Layout.preferredWidth: 72
        text: root.label
        color: AppTheme.textSecondary
        font.pixelSize: AppTheme.fontSizeBody
    }
    Rectangle {
        implicitWidth: AppTheme.iconSizeSm
        implicitHeight: AppTheme.iconSizeSm
        radius: AppTheme.controlRadius
        color: root.value
        border.color: AppTheme.outline
    }
    QQC.TextField {
        id: input
        objectName: root.inputObjectName
        Layout.fillWidth: true
        text: root.value
        color: AppTheme.textPrimary
        font.pixelSize: AppTheme.fontSizeBody
        validator: RegularExpressionValidator { regularExpression: /^#[0-9A-Fa-f]{6}$/ }
        onEditingFinished: root.colorCommitted(text)
        background: Rectangle {
            color: AppTheme.surfaceContainer
            border.color: parent.activeFocus ? AppTheme.accent : AppTheme.outline
            radius: AppTheme.controlRadius
        }
        Connections {
            target: root
            function onValueChanged(): void {
                if (!input.activeFocus)
                    input.text = root.value
            }
        }
    }
}
