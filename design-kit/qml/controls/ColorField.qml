import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string label: ""
    property string value: "#000000"
    property string inputObjectName: ""
    signal colorCommitted(string color)
    spacing: Theme.controlSpacing

    Text {
        Layout.preferredWidth: 72
        text: root.label
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(12)
    }
    ColorSwatch {
        Layout.preferredWidth: 18
        Layout.preferredHeight: 18
        color: root.value
    }
    TextField {
        id: input
        objectName: root.inputObjectName
        Layout.fillWidth: true
        text: root.value
        validator: RegularExpressionValidator { regularExpression: /^#[0-9A-Fa-f]{6}$/ }
        onEditingFinished: root.colorCommitted(text)
        Connections {
            target: root
            function onValueChanged(): void {
                if (!input.activeFocus)
                    input.text = root.value
            }
        }
    }
}
