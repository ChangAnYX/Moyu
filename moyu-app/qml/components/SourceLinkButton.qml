import QtQuick
import DesignKit as DK

DK.Button {
    id: control

    contentColor: enabled ? AppTheme.accent : AppTheme.textTertiary
    font.pixelSize: AppTheme.fontSizeMicro
    icon.width: AppTheme.iconSizeXs
    icon.height: AppTheme.iconSizeXs
    spacing: AppTheme.spacingXs
    implicitHeight: AppTheme.iconSizeMd
    implicitWidth: Math.max(implicitContentWidth + AppTheme.spacingMd,
                            iconOnly ? 36 : 80)

    background: Rectangle {
        radius: AppTheme.controlRadius
        border.width: AppTheme.controlBorderWidth
        border.color: !control.enabled ? AppTheme.outlineVariant : AppTheme.accent
        color: !control.enabled ? AppTheme.surfaceContainerLow
               : AppTheme.accentContainer
    }
}
