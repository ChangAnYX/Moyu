import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: root
    property bool clearable: true
    leftPadding: 30
    rightPadding: clearable && text.length ? 28 : 10

    background: Rectangle {
        radius: Theme.radius
        color: Theme.inputBackground
        border.width: root.activeFocus ? 1.5 : 1
        border.color: root.activeFocus ? Theme.blue : Theme.borderStrong
    }
    Icon {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        color: Theme.muted
        size: 17
    }
    Icon {
        visible: root.clearable && root.text.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        name: "cancel"
        color: Theme.muted
        size: 16
        TapHandler { onTapped: root.clear() }
    }
}
