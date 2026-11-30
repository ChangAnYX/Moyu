import QtQuick

TextField {
    id: root
    property bool clearable: true
    leftPadding: 30
    rightPadding: clearable && text.length ? 28 : 10

    background: Rectangle {
        radius: Theme.controlRadius
        color: Theme.inputBackground
        border.width: root.activeFocus ? 1.5 : 1
        border.color: root.activeFocus ? Theme.blue : Theme.borderStrong
    }
    Text {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: "⌕"
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(17)
    }
    Text {
        visible: root.clearable && root.text.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: "×"
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(16)
        TapHandler { onTapped: root.clear() }
    }
}
