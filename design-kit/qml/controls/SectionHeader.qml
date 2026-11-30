import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title: ""
    property string description: ""
    spacing: 3

    Text {
        text: root.title
        color: Theme.text
        font.pixelSize: Theme.scaledFont(14)
        font.bold: true
    }
    Text {
        visible: root.description.length > 0
        text: root.description
        color: Theme.dim
        font.pixelSize: Theme.scaledFont(10)
        wrapMode: Text.Wrap
    }
}
