import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: control
    implicitWidth: Math.max(140, contentWidth + leftPadding + rightPadding)
    implicitHeight: 36
    color: Theme.text
    placeholderTextColor: Theme.dim
    selectionColor: Theme.blueWash
    selectedTextColor: Theme.text
    verticalAlignment: TextInput.AlignVCenter

    background: Rectangle {
        color: Theme.panel
        radius: Theme.controlRadius
        border.width: control.activeFocus ? 1.5 : 1
        border.color: control.activeFocus ? Theme.blue : Theme.borderStrong
        Text {
            anchors.fill: parent
            anchors.leftMargin: control.leftPadding
            anchors.rightMargin: control.rightPadding
            text: control.placeholderText
            color: control.placeholderTextColor
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            visible: control.length === 0 && control.preeditText.length === 0
        }
    }
}

