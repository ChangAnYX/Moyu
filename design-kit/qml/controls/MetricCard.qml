import QtQuick
import QtQuick.Layouts

Panel {
    id: root
    property string label: ""
    property string value: ""
    property string note: ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 13
        spacing: 2
        Text { text: root.label; color: Theme.muted; font.pixelSize: Theme.scaledFont(11) }
        Text { text: root.value; color: Theme.text; font.pixelSize: Theme.scaledFont(24); font.bold: true }
        Text { text: root.note; color: Theme.dim; font.pixelSize: Theme.scaledFont(10); elide: Text.ElideRight; Layout.fillWidth: true }
    }
}
