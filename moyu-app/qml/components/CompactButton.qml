import QtQuick
import DesignKit as DK

DK.Button {
    font.pixelSize: AppTheme.scaledFont(11)
    icon.width: 12
    icon.height: 12
    spacing: 2
    implicitHeight: AppTheme.compactButtonHeight
    implicitWidth: Math.max(implicitContentWidth + 18, iconOnly ? 35 : 0)
}
