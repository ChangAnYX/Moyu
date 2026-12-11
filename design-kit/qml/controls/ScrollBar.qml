import QtQuick
import QtQuick.Templates as T

T.ScrollBar {
    id: control

    property color thumbColor: Theme.neutralTextDisabled
    property color thumbHoverColor: Theme.accentSurface
    property color thumbPressedColor: Theme.accentPressed

    implicitWidth: 11
    implicitHeight: 11
    padding: 0
    hoverEnabled: true
    minimumSize: 0.08
    visible: policy !== T.ScrollBar.AlwaysOff && size < 1

    contentItem: Item {
        Rectangle {
            objectName: "scrollBarVerticalThumb"
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: control.hovered || control.pressed ? Math.min(8, parent.width) : Math.min(3, parent.width)
            radius: width / 2
            color: control.pressed ? control.thumbPressedColor
                 : control.hovered ? control.thumbHoverColor : control.thumbColor
            opacity: control.active || control.hovered ? 0.85 : 0.55
            visible: control.orientation === Qt.Vertical
            Behavior on width { NumberAnimation { duration: Theme.motionFast } }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: control.hovered || control.pressed ? Math.min(8, parent.height) : Math.min(3, parent.height)
            radius: height / 2
            color: control.pressed ? control.thumbPressedColor
                 : control.hovered ? control.thumbHoverColor : control.thumbColor
            opacity: control.active || control.hovered ? 0.85 : 0.55
            visible: control.orientation === Qt.Horizontal
            Behavior on height { NumberAnimation { duration: Theme.motionFast } }
        }
    }
    background: Item { }
}

