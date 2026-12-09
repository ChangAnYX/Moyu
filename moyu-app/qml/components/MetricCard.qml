import QtQuick
import QtQuick.Layouts

import DesignKit as DK

Panel {
    id: root
    property string label: ""
    property string value: ""
    property string note: ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.spacingMd
        spacing: AppTheme.spacingXs
        Text { text: root.label; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
        Text { text: root.value; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle1; font.bold: true }
        Text { text: root.note; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; elide: Text.ElideRight; Layout.fillWidth: true }
    }
}
