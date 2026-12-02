import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts

Popup {
    id: root
    property string heading: ""
    property string message: ""
    property string acceptText: qsTr("确认")
    property string cancelText: qsTr("取消")
    property bool destructive: false
    signal accepted()

    parent: T.Overlay.overlay
    width: Math.min(450, parent ? parent.width - 32 : 450)
    height: 205
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 55
            Layout.leftMargin: 18
            Layout.rightMargin: 13
            Text { text: root.heading; color: Theme.text; font.pixelSize: Theme.scaledFont(16); font.bold: true; Layout.fillWidth: true }
            Button { iconName: "cancel"; compact: true; onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 18
            text: root.message
            color: Theme.muted
            font.pixelSize: Theme.scaledFont(12)
            wrapMode: Text.Wrap
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Item { Layout.fillWidth: true }
            Button { text: root.cancelText; compact: true; onClicked: root.close() }
            Button {
                objectName: "confirmDialogAccept"
                text: root.acceptText
                compact: true
                primary: true
                onClicked: { root.close(); root.accepted() }
            }
        }
    }
}
