import QtQuick
import DesignKit as DK

DK.Button {
    id: control

    contentColor: enabled ? DK.Theme.blue : DK.Theme.dim
    font.pixelSize: DK.Theme.scaledFont(9)
    icon.width: 12
    icon.height: 12
    spacing: 4
    implicitHeight: 20
    implicitWidth: Math.max(implicitContentWidth + 12, iconOnly ? 35 : 82)

    background: Rectangle {
        radius: DK.Theme.radius
        opacity: control.enabled ? 1 : 0.45
        border.width: 1
        border.color: control.hovered ? DK.Theme.blue : DK.Theme.selectionBorder
        color: DK.Theme.blueWash
    }
}
