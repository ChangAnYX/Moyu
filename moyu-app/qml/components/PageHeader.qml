import QtQuick
import QtQuick.Layouts

import DesignKit as DK

ColumnLayout {
    id: root
    property string eyebrow: ""
    property string title: ""
    property string description: ""
    spacing: AppTheme.pageHeaderSpacing

    Text {
        visible: root.eyebrow.length > 0
        text: root.eyebrow
        color: DK.Theme.blue
        font.pixelSize: DK.Theme.scaledFont(10)
        font.bold: true
        font.letterSpacing: 1.5
    }
    Text {
        text: root.title
        color: DK.Theme.text
        font.pixelSize: DK.Theme.scaledFont(25)
        font.bold: true
    }
    Text {
        visible: root.description.length > 0
        text: root.description
        color: DK.Theme.muted
        font.pixelSize: DK.Theme.scaledFont(12)
    }
}
