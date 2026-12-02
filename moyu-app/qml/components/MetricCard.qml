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
        Text { text: root.label; color: DK.Theme.muted; font.pixelSize: DK.Theme.scaledFont(11) }
        Text { text: root.value; color: DK.Theme.text; font.pixelSize: DK.Theme.scaledFont(24); font.bold: true }
        Text { text: root.note; color: DK.Theme.dim; font.pixelSize: DK.Theme.scaledFont(10); elide: Text.ElideRight; Layout.fillWidth: true }
    }
}
