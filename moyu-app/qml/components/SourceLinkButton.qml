import QtQuick
import DesignKit as DK

DK.Button {
    id: control

    contentColor: enabled ? AppTheme.blue : AppTheme.dim
    font.pixelSize: AppTheme.scaledFont(9)
    icon.width: 12
    icon.height: 12
    spacing: 4
    implicitHeight: 20
    implicitWidth: Math.max(implicitContentWidth + 12, iconOnly ? 35 : 82)

    background: Rectangle {
        radius: AppTheme.controlRadius
        border.width: 1
        border.color: !control.enabled ? AppTheme.border
                      : control.down || control.hovered ? AppTheme.blue : AppTheme.selectionBorder
        color: !control.enabled ? AppTheme.panel
               : control.down ? AppTheme.selection : AppTheme.blueWash
    }
}
