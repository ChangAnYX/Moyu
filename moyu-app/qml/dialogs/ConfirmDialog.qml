import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "FormSpecs.js" as FormSpecs

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimSoft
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
    padding: AppTheme.spacingNone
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
        spacing: AppTheme.spacingNone
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 55
            Layout.leftMargin: AppTheme.spacingLg
            Layout.rightMargin: AppTheme.spacingMd
            Text {
                text: root.heading
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeTitle2
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton { iconName: "cancel"; onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: AppTheme.spacingLg
            text: root.errorMessage || root.message
            color: AppTheme.textSecondary
            font.pixelSize: AppTheme.fontSizeBody
            wrapMode: Text.Wrap
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.leftMargin: AppTheme.spacingLg
            Layout.rightMargin: AppTheme.spacingLg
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

