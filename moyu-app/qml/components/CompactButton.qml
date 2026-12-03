import QtQuick
import DesignKit as DK

DK.Button {
    font.pixelSize: DK.Theme.scaledFont(11)
    icon.width: 14
    icon.height: 14
    implicitHeight: AppTheme.compactButtonHeight
    implicitWidth: Math.max(implicitContentWidth + 18, iconOnly ? 35 : 0)
}
