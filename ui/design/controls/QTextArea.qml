import QtQuick
import QtQuick.Templates as T

T.TextArea {
    id: control
    implicitWidth: Math.max(140, contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(36, contentHeight + topPadding + bottomPadding)
    padding: 9
    wrapMode: TextEdit.Wrap
    color: Appearance.text
    placeholderTextColor: Appearance.dim
    selectionColor: Appearance.blueWash
    selectedTextColor: Appearance.text

    background: Rectangle {
        color: Appearance.panel
        radius: Appearance.controlRadius
        border.width: control.activeFocus ? 1.5 : 1
        border.color: control.activeFocus ? Appearance.blue : Appearance.borderStrong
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
