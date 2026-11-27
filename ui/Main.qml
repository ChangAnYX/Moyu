import QtQuick
import QtQuick.Templates as T
import Moyu
import Moyu.Design

T.ApplicationWindow {
    id: window
    width: 1380
    height: 850
    visible: false
    title: AppController.projectTitle
    color: Appearance.background

    AppLayout {
        anchors.fill: parent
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

    Rectangle {
        id: toast
        property alias message: toastText.text
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: Math.max(180, toastText.implicitWidth + 34)
        height: 42
        radius: 10
        color: Appearance.panelHover
        border.color: Appearance.borderStrong
        opacity: 0
        z: 100
        Text {
            id: toastText
            anchors.centerIn: parent
            color: Appearance.text
            font.pixelSize: 12
        }
        function show(message: string): void {
            toast.message = message;
            toast.opacity = 1;
            toastTimer.restart();
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }
        }
        Timer {
            id: toastTimer
            interval: 2200
            onTriggered: toast.opacity = 0
        }
    }
    Rectangle {
        objectName: "fpsIndicator"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 12
        anchors.bottomMargin: 9
        width: 72
        height: 22
        radius: 5
        color: Appearance.topbar
        border.color: Appearance.borderStrong
        z: 90

        Text {
            objectName: "fpsLabel"
            anchors.centerIn: parent
            text: "FPS " + FpsMonitor.fps
            color: Appearance.mint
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
