import QtQuick
import QtQuick.Templates as T

T.TextArea {
    id: control
    implicitWidth: Math.max(140, contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(36, contentHeight + topPadding + bottomPadding)
    padding: 9
    wrapMode: TextEdit.Wrap
    color: Theme.text
    placeholderTextColor: Theme.dim
    selectionColor: Theme.blueWash
    selectedTextColor: Theme.text

    background: Rectangle {
        color: Theme.panel
        radius: Theme.controlRadius
        border.width: control.activeFocus ? 1.5 : 1
        border.color: control.activeFocus ? Theme.blue : Theme.borderStrong
        Text {
            anchors.fill: parent
            anchors.margins: control.padding
            text: control.placeholderText
            color: control.placeholderTextColor
            font: control.font
            wrapMode: Text.Wrap
            visible: control.length === 0 && control.preeditText.length === 0
        }
    }
}

