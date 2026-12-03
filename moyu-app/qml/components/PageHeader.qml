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
        color: AppTheme.blue
        font.pixelSize: AppTheme.scaledFont(10)
        font.bold: true
        font.letterSpacing: 1.5
    }
    Text {
        text: root.title
        color: AppTheme.text
        font.pixelSize: AppTheme.scaledFont(25)
        font.bold: true
    }
    Text {
        visible: root.description.length > 0
        text: root.description
        color: AppTheme.muted
        font.pixelSize: AppTheme.scaledFont(12)
    }
}
