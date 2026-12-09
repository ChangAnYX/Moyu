import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string eyebrow: ""
    property string title: ""
    property string description: ""
    default property alias actions: actionLayout.data

    implicitHeight: 72

    RowLayout {
        id: headerLayout
        anchors.fill: parent
        spacing: AppTheme.spacingLg

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: AppTheme.spacingXs

            Text {
                visible: root.eyebrow.length > 0
                text: root.eyebrow
                color: AppTheme.accent
                font.pixelSize: AppTheme.fontSizeCaption
                font.bold: true
                font.letterSpacing: AppTheme.eyebrowLetterSpacing
            }

            Text {
                text: root.title
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeTitle1
                font.bold: true
            }

            Text {
                visible: root.description.length > 0
                text: root.description
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeBody
            }
        }

        RowLayout {
            id: actionLayout
            Layout.alignment: Qt.AlignBottom | Qt.AlignRight
            spacing: AppTheme.spacingXs
        }
    }
}
