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
           : appLayout.welcomeVisible ? qsTr("墨语") : UiState.project.projectTitle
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
        onSubmitted: (kind, values, context) => {
            let result
            if (kind === "project") result = UiState.project.createWithFirstVolume(values)
            else if (kind === "volume") result = UiState.writing.createVolume(values)
            else if (kind === "chapter") result = UiState.writing.createChapter(values, context)
            else if (kind === "character" || kind === "lore")
                result = UiState.story.createRecord(kind, values)
            else result = { ok: false, message: qsTr("暂不支持此表单") }
            if (result.ok) {
                formDialog.close()
                UiState.formCompleted(kind, result.id || "")
            } else
                formDialog.errorMessage = result.message
        }
    }
    ConfirmDialog {
        id: confirmDialog
        onConfirmed: (kind, targetId) => {
            let result
            if (kind === "remove-lore") result = UiState.story.removeLore(targetId)
            else if (kind === "remove-volume") result = UiState.writing.removeVolume(targetId)
            else if (kind === "remove-project" || kind === "archive-project")
                result = UiState.project.changeAvailability(targetId, kind === "archive-project")
            else result = { ok: false, message: qsTr("暂不支持此操作") }
            if (result.ok)
                confirmDialog.close()
            else
                confirmDialog.errorMessage = result.message || qsTr("操作失败，请重试")
        }
    }
    ReaderOverlay {
        id: readerOverlay
    }
    CastDialog {
        id: castPickerDialog
    }
    ReferenceDialog {
        id: referencePickerDialog
        onSelectionConfirmed: ids => {
            UiState.aiReferenceIds = ids
        }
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
        target: UiState
        function onToastRequested(message: string): void {
            toast.show(message);
        }
        function onFormRequested(kind: string, context: string): void {
            formDialog.openFor(kind, context, "");
        }
        function onConfirmRequested(kind: string, id: string): void {
            confirmDialog.openFor(kind, id);
        }
        function onReaderRequested(chapterId: string): void {
            readerOverlay.openFor();
        }
        function onCastDialogRequested(chapterId: string): void {
            castPickerDialog.returnFocusItem = window.activeFocusItem;
            castPickerDialog.openFor(chapterId);
        }
        function onReferenceDialogRequested(): void {
            referencePickerDialog.returnFocusItem = window.activeFocusItem;
            referencePickerDialog.openFor();
        }
    }
}

