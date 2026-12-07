import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/FormSpecs.js" as FormSpecs

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimModeless
    id: root
    objectName: "confirmDialog"
    property string heading: ""
    property string message: ""
    property string acceptText: qsTr("确认")
    property string cancelText: qsTr("取消")
    property string actionKind: ""
    property string targetId: ""
    signal confirmed(string kind, string targetId)
    property string errorMessage: ""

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
        const definition = FormSpecs.confirmDefinition(kind);
        if (!definition.heading)
            return;
        actionKind = kind;
        targetId = id;
        heading = definition.heading;
        message = definition.message;
        errorMessage = "";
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
                color: AppTheme.text
                font.pixelSize: AppTheme.scaledFont(16)
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton { iconName: "cancel"; onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: AppTheme.border }
        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 18
            text: root.errorMessage || root.message
            color: AppTheme.muted
            font.pixelSize: AppTheme.scaledFont(12)
            wrapMode: Text.Wrap
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: AppTheme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Item { Layout.fillWidth: true }
            CompactButton { text: root.cancelText; onClicked: root.close() }
            CompactButton {
                objectName: "confirmDialogAccept"
                text: root.acceptText
                primary: true
                onClicked: root.confirmed(root.actionKind, root.targetId)
            }
        }
    }
}

