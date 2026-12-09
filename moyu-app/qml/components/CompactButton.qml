import QtQuick
import DesignKit as DK

DK.Button {
    font.pixelSize: AppTheme.fontSizeBodySmall
    icon.width: AppTheme.iconSizeXs
    icon.height: AppTheme.iconSizeXs
    spacing: AppTheme.spacingXs
    implicitHeight: 28
    implicitWidth: Math.max(implicitContentWidth + AppTheme.spacingLg,
                            iconOnly ? 36 : AppTheme.spacingNone)
}
