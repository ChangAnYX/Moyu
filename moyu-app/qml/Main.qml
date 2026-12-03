import QtQuick
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK

QQC.ApplicationWindow {
    id: window
    width: 1380
    height: 900
    visible: false
    title: appLayout.inboxVisible ? qsTr("灵感收件箱 - 墨语")
           : appLayout.welcomeVisible ? qsTr("墨语") : AppController.projectTitle
    color: AppTheme.background
    property bool startupWelcome: true
    property bool settingsPrewarmEnabled: true
    Component.onCompleted: AppTheme.apply()

    AppLayout {
        id: appLayout
        anchors.fill: parent
        startupWelcome: window.startupWelcome
        settingsPrewarmEnabled: window.settingsPrewarmEnabled
        onAppearanceRequested: appearanceDialog.open()
    }

    AppearanceDialog { id: appearanceDialog }

    FormDialog {
        id: formDialog
        onSubmitted: (kind, values, context) => AppController.submitForm(kind, values, context)
    }
    ConfirmDialog {
        id: confirmDialog
        onConfirmed: (kind, targetId) => AppController.confirmAction(kind, targetId)
    }
    ReaderOverlay {
        id: readerOverlay
    }
    CastDialog {
        id: castPickerDialog
    }
    ReferenceDialog {
        id: referencePickerDialog
    }

    DK.Toast {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        z: 100
    }
    Rectangle {
        objectName: "fpsIndicator"
        visible: appLayout.inProject
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 12
        anchors.bottomMargin: 39
        width: 72
        height: 22
        radius: 5
        color: AppTheme.topbar
        border.color: AppTheme.borderStrong
        z: 1

        Text {
            objectName: "fpsLabel"
            anchors.centerIn: parent
            text: "FPS " + FpsMonitor.fps
            color: AppTheme.mint
            font.family: "Consolas"
            font.pixelSize: 10
            font.bold: true
        }
    }
    Connections {
        target: AppController
        function onToastRequested(message: string): void {
            toast.show(message);
        }
        function onFormRequested(kind: string, context: string): void {
            formDialog.openFor(kind, context);
        }
        function onConfirmRequested(kind: string, id: string): void {
            confirmDialog.openFor(kind, id);
        }
        function onReaderRequested(chapterId: string): void {
            readerOverlay.openFor();
        }
        function onCastDialogRequested(): void {
            castPickerDialog.returnFocusItem = window.activeFocusItem;
            castPickerDialog.open();
        }
        function onReferenceDialogRequested(): void {
            referencePickerDialog.returnFocusItem = window.activeFocusItem;
            referencePickerDialog.open();
        }
        function onCastDialogChanged(): void {
            if (!AppController.castDialog.active && castPickerDialog.visible)
                castPickerDialog.close();
        }
        function onReferenceDialogChanged(): void {
            if (!AppController.referenceDialog.active && referencePickerDialog.visible)
                referencePickerDialog.close();
        }
    }
}

