import QtQuick
import QtQuick.Templates as T

T.ScrollBar {
    id: control
    implicitWidth: Theme.scrollbarWidth
    implicitHeight: Theme.scrollbarWidth
    padding: 2
    minimumSize: 0.08
    visible: policy !== T.ScrollBar.AlwaysOff && size < 1

    contentItem: Rectangle {
        radius: width / 2
        color: control.pressed ? Theme.blueStrong
             : control.hovered ? Theme.blue : Theme.dim
        opacity: control.active || control.hovered ? 0.85 : 0.55
    }
    background: Item { }
}

