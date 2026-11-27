import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

QPopup {
    id: root
    objectName: "confirmDialog"
    property string actionKind: ""
    property string targetId: ""
    property string heading: ""
    property string message: ""
    signal confirmed(string kind, string targetId)

    parent: T.Overlay.overlay
    width: Math.min(450, parent ? parent.width - 32 : 450)
    height: 205
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside

    function openFor(kind: string, id: string): void {
        const definition = AppController.confirmDefinition(kind, id);
        if (!definition.heading)
            return;
        actionKind = kind;
        targetId = id;
        heading = definition.heading;
        message = definition.message;
        open();
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 55
            Layout.leftMargin: 18
            Layout.rightMargin: 13
            Text {
                text: root.heading
                color: Appearance.text
                font.pixelSize: 16
                font.bold: true
                Layout.fillWidth: true
            }
            QButton { text: "×"; compact: true; onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 18
            text: root.message
            color: Appearance.muted
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Item { Layout.fillWidth: true }
            QButton { text: "取消"; compact: true; onClicked: root.close() }
            QButton {
                objectName: "confirmDialogAccept"
                text: "确认"
                compact: true
                primary: true
                onClicked: {
                    root.close();
                    root.confirmed(root.actionKind, root.targetId);
                }
            }
        }
    }
}
