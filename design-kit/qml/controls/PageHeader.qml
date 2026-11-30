import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string eyebrow: ""
    property string title: ""
    property string description: ""
    spacing: Theme.pageHeaderSpacing

    Text {
        visible: root.eyebrow.length > 0
        text: root.eyebrow
        color: Theme.blue
        font.pixelSize: Theme.scaledFont(10)
        font.bold: true
        font.letterSpacing: 1.5
    }
    Text {
        text: root.title
        color: Theme.text
        font.pixelSize: Theme.scaledFont(25)
        font.bold: true
    }
    Text {
        visible: root.description.length > 0
        text: root.description
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(12)
    }
}
