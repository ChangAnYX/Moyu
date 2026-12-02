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
    spacing: AppTheme.controlSpacing

    Text {
        Layout.preferredWidth: 72
        text: root.label
        color: DK.Theme.muted
        font.pixelSize: DK.Theme.scaledFont(12)
    }
    Rectangle {
        implicitWidth: 18
        implicitHeight: 18
        radius: AppTheme.cornerRadius
        color: root.value
        border.color: DK.Theme.borderStrong
    }
    QQC.TextField {
        id: input
        objectName: root.inputObjectName
        Layout.fillWidth: true
        text: root.value
        color: DK.Theme.text
        font.pixelSize: DK.Theme.scaledFont(12)
        validator: RegularExpressionValidator { regularExpression: /^#[0-9A-Fa-f]{6}$/ }
        onEditingFinished: root.colorCommitted(text)
        background: Rectangle {
            color: DK.Theme.inputBackground
            border.color: parent.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong
            radius: AppTheme.cornerRadius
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
