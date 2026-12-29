import QtQuick
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK
import "api/Utils.js" as ApiUtils

QQC.ApplicationWindow {
    id: window
    width: 1380
    height: 900
    visible: false
    title: appLayout.applicationSettingsVisible ? qsTr("应用设置 - 墨语")
           : appLayout.inboxVisible ? qsTr("灵感收件箱 - 墨语")
           : appLayout.welcomeVisible ? qsTr("墨语") : projectCatalog.projectTitle
    color: AppTheme.surface
    property bool startupWelcome: true
    property bool settingsPrewarmEnabled: true
    Component.onCompleted: AppTheme.apply()
    onClosing: event => {
        if (!appLayout.flushPendingEdits()) event.accepted = false
    }

    ProjectCatalog { id: projectCatalog }

    AppLayout {
        id: appLayout
        anchors.fill: parent
        catalog: projectCatalog
        startupWelcome: window.startupWelcome
        settingsPrewarmEnabled: window.settingsPrewarmEnabled
    }

    FormDialog {
        id: formDialog
        onSubmitted: (kind, values, context) => {
            try {
                let created
                if (kind === "project") {
                    if (!appLayout.flushPendingEdits())
                        throw ApiUtils.apiError(400, qsTr("请先保存当前章节正文"))
                    const title = (values.title || "").trim()
                    const firstVolume = (values.volume_title || "").trim()
                    if (!title || !firstVolume) throw ApiUtils.apiError(400, qsTr("书名和首卷名称不能为空"))
                    created = ProjectAPI.createWithFirstVolume(
                        { title: title, genre: (values.genre || "").trim() }, { title: firstVolume }).project
                    appLayout.openProject(created.id)
                } else if (kind === "volume") {
                    created = ProjectAPI.createVolume(UiState.currentProjectId, (values.title || "").trim())
                } else if (kind === "chapter") {
                    created = WritingAPI.createChapter(context, (values.title || "").trim())
                    UiState.selectedChapterId = created.id
                } else if (kind === "character" || kind === "lore") {
                    const name = (values.name || "").trim()
                    if (!name) throw ApiUtils.apiError(400, qsTr("名称不能为空"))
                    created = EntityAPI.create(kind === "character" ? "personas" : "lore_entries",
                        kind === "character"
                            ? { name: name, profile_kind: "character", role: (values.role || "").trim() }
                            : { name: name, category: (values.category || "").trim() },
                        { project_id: UiState.currentProjectId })
                    if (kind === "character") UiState.selectedCharacterId = created.id
                } else throw ApiUtils.apiError(400, qsTr("暂不支持此表单"))
                formDialog.close()
                UiState.formCompleted(kind, created?.id || "")
            } catch (error) {
                formDialog.errorMessage = ApiUtils.userMessage(error, error.message || qsTr("创建失败"))
            }
        }
    }
    ConfirmDialog {
        id: confirmDialog
        onConfirmed: (kind, targetId) => {
            try {
                if (kind === "remove-lore") {
                    StoryAPI.deleteLoreEntry(targetId)
                } else if (kind === "remove-volume") {
                    ProjectAPI.deleteVolume(targetId)
                } else if (kind === "remove-project" || kind === "archive-project") {
                    const changingCurrentProject = targetId === UiState.currentProjectId
                    if (changingCurrentProject && !appLayout.beginCurrentProjectMutation())
                        throw ApiUtils.apiError(400, qsTr("请先保存当前章节正文"))
                    if (kind === "archive-project") ProjectAPI.setArchived(targetId, true)
                    else ProjectAPI.remove(targetId)
                    if (changingCurrentProject) appLayout.finishCurrentProjectMutation(true)
                } else throw ApiUtils.apiError(400, qsTr("暂不支持此操作"))
                confirmDialog.close()
            } catch (error) {
                appLayout.finishCurrentProjectMutation(false)
                confirmDialog.errorMessage = ApiUtils.userMessage(error,
                    error.code === 400 ? qsTr("至少需要保留一个未归档项目") : qsTr("操作失败，请重试"))
            }
        }
    }
    ReaderOverlay {
        id: readerOverlay
        catalog: projectCatalog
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
        anchors.bottomMargin: AppTheme.spacingXl
    }
    Rectangle {
        objectName: "fpsIndicator"
        visible: appLayout.inProject && !appLayout.applicationSettingsVisible
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: AppTheme.spacingMd
        anchors.bottomMargin: AppTheme.spacingXl + AppTheme.spacingMd
        width: 72
        height: AppTheme.iconSizeMd
        radius: AppTheme.radiusSm
        color: AppTheme.surfaceContainerLowest
        border.color: AppTheme.outline

        Text {
            objectName: "fpsLabel"
            anchors.centerIn: parent
            text: "FPS " + FpsMonitor.fps
            color: AppTheme.success
            font.family: "Consolas"
            font.pixelSize: AppTheme.fontSizeCaption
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

