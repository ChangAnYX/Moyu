import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: control
    implicitWidth: Math.max(140, contentWidth + leftPadding + rightPadding)
    implicitHeight: 36
    leftPadding: 10
    rightPadding: 10
    color: Appearance.text
    placeholderTextColor: Appearance.dim
    selectionColor: Appearance.blueWash
    selectedTextColor: Appearance.text
    verticalAlignment: TextInput.AlignVCenter

    background: Rectangle {
        color: Appearance.panel
        radius: Appearance.controlRadius
        border.width: control.activeFocus ? 1.5 : 1
        border.color: control.activeFocus ? Appearance.blue : Appearance.borderStrong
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
