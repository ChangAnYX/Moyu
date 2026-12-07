import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string eyebrow: ""
    property string title: ""
    property string description: ""
    default property alias actions: actionLayout.data

    implicitHeight: AppTheme.pageHeaderHeight

    RowLayout {
        id: headerLayout
        anchors.fill: parent
        spacing: AppTheme.pageSpacing

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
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

        RowLayout {
            id: actionLayout
            Layout.alignment: Qt.AlignBottom | Qt.AlignRight
            spacing: AppTheme.pageHeaderSpacing
        }
    }
}
