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
        anchors.margins: 13
        spacing: 2
        Text { text: root.label; color: AppTheme.muted; font.pixelSize: AppTheme.scaledFont(11) }
        Text { text: root.value; color: AppTheme.text; font.pixelSize: AppTheme.scaledFont(24); font.bold: true }
        Text { text: root.note; color: AppTheme.dim; font.pixelSize: AppTheme.scaledFont(10); elide: Text.ElideRight; Layout.fillWidth: true }
    }
}
