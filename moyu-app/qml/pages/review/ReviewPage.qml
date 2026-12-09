import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils

Item {
    id: root
    property var volumeRows: []
    property var chapterRows: []
    property string chapterLoadError: ""
    property string chapterSaveError: ""
    readonly property int chapterCount: chapterRows.length
    readonly property int draftCount: chapterRows.filter(row => row.status_code === qsTr("草稿")).length
    readonly property int reviewCount: chapterRows.filter(row => row.status_code === qsTr("待审阅")).length
    readonly property int finalCount: chapterRows.filter(row => row.status_code === qsTr("已定稿")).length
    readonly property var currentChapter: chapterRows.find(row => row.id === UiState.selectedChapterId) || ({})
    readonly property string chapterTitle: currentChapter.title || ""
    readonly property string chapterStatus: currentChapter.status_code || ""
    readonly property int currentChapterNumber: orderedChapters().findIndex(row =>
        row.id === UiState.selectedChapterId) + 1
    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }
    function chapters() {
        const volumeTitles = new Map(volumeRows.map(row => [row.id, row.title]))
        return orderedChapters().map((row, index) => ({ itemId: row.id,
            title: row.title, subtitle: volumeTitles.get(row.volume_id) || "",
            number: index + 1, status: row.status_code || qsTr("草稿") }))
    }
    function reloadChapters() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "title", "sort_order"], sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "title", "volume_id", "sort_order", "status_code"] }).rows
            volumeRows = volumes
            chapterRows = chapters
            if (!chapters.some(row => row.id === UiState.selectedChapterId))
                UiState.selectedChapterId = orderedChapters()[0]?.id || ""
            chapterLoadError = ""
        } catch (error) {
            chapterLoadError = ApiUtils.userMessage(error, qsTr("加载章节失败"))
        }
    }
    function setChapterStatus(status) {
        if (!UiState.selectedChapterId) return false
        try {
            EntityAPI.update("chapters", UiState.selectedChapterId, { status_code: status },
                { project_id: UiState.currentProjectId })
            chapterSaveError = ""
            return true
        } catch (error) {
            chapterSaveError = ApiUtils.userMessage(error, qsTr("保存章节状态失败"))
            return false
        }
    }
    VersionState { id: versionState; app: UiState }
    Component.onCompleted: { reloadChapters(); versionState.reloadVersions() }
    Connections {
        target: UiState
        function onSelectedChapterIdChanged() { versionState.reloadVersions() }
        function onCurrentProjectIdChanged() { root.reloadChapters(); versionState.reloadVersions() }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (scope?.project_id && scope.project_id !== UiState.currentProjectId) return
            if (["chapters", "volumes"].includes(entityKey)) root.reloadChapters()
            if (entityKey === "chapter_versions") versionState.reloadVersions()
        }
    }
    FormDialog {
        id: versionForm
        onSubmitted: (kind, values, context) => {
            const result = versionState.saveVersion(kind, values, context)
            if (result.ok) {
                versionForm.close()
                UiState.formCompleted(kind, result.id || "")
            } else versionForm.errorMessage = result.message
        }
    }
    ConfirmDialog {
        id: restoreConfirmation
        onConfirmed: (kind, targetId) => {
            const result = versionState.restoreVersion(targetId)
            if (result.ok) restoreConfirmation.close()
            else restoreConfirmation.errorMessage = result.message
        }
    }
    function openVersionForm(kind, id) {
        versionForm.openFor(kind, id || "", versionState.versionById(id).label || "")
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.spacingLg
        spacing: AppTheme.spacingLg
        RowLayout {
            visible: root.chapterLoadError !== "" || root.chapterSaveError !== ""
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: root.chapterSaveError || root.chapterLoadError
                color: AppTheme.errorColor
                wrapMode: Text.Wrap
            }
            DK.Button { visible: root.chapterLoadError !== "";
                text: qsTr("重试"); onClicked: root.reloadChapters() }
        }
        PageHeader {
            Layout.alignment: Qt.AlignTop
            eyebrow: qsTr("WORKFLOW / 05")
            title: qsTr("审阅")
            description: qsTr("章节状态、重要版本与正文对比。")
            Layout.fillWidth: true

            DK.Button {
                objectName: "compareLatestVersions"
                text: qsTr("⇄ 比较最近版本")
                primary: true
                enabled: versionState.selectedVersionCount >= 2
                opacity: enabled ? 1 : 0.5
                onClicked: versionState.compareLatestVersions()
                Layout.alignment: Qt.AlignVCenter
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: AppTheme.spacingMd
            Repeater {
                model: [
                    {
                        title: "草稿",
                        count: root.draftCount,
                        color: AppTheme.accent
                    },
                    {
                        title: "待审阅",
                        count: root.reviewCount,
                        color: AppTheme.warning
                    },
                    {
                        title: "已定稿",
                        count: root.finalCount,
                        color: AppTheme.success
                    },
                    {
                        title: "版本记录",
                        count: versionState.versionCount,
                        color: AppTheme.secondaryAccent
                    }
                ]
                delegate: Panel {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: AppTheme.spacingLg
                        spacing: AppTheme.spacingXs
                        Text {
                            text: modelData.count
                            color: modelData.color
                            font.pixelSize: AppTheme.fontSizeTitle2
                            font.bold: true
                        }
                        Text {
                            text: modelData.title
                            color: AppTheme.textSecondary
                            font.pixelSize: AppTheme.fontSizeCaption
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.spacingMd
            Panel {
                Layout.preferredWidth: Math.max(280, (root.width - 46) * 0.35)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.spacingLg
                    spacing: AppTheme.spacingMd
                    RowLayout {
                        Text {
                            text: qsTr("章节进度")
                            color: AppTheme.textPrimary
                            font.pixelSize: AppTheme.fontSizeTitle4
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: root.chapterCount + " 章"
                            color: AppTheme.textTertiary
                            font.pixelSize: AppTheme.fontSizeCaption
                        }
                    }
                    ListView {
                        id: reviewChapters
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: root.chapters()
                        clip: true
                        spacing: AppTheme.spacingSm
                        delegate: Rectangle {
                            required property string itemId
                            required property string title
                            required property string subtitle
                            required property int number
                            required property string status
                            width: reviewChapters.width
                            height: 64
                            radius: AppTheme.panelRadius
                            color: itemId === UiState.selectedChapterId ? AppTheme.accentContainer : reviewMouse.containsMouse ? AppTheme.surfaceContainerHigh : AppTheme.transparent
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: AppTheme.spacingSm
                                spacing: AppTheme.spacingSm
                                Text {
                                    text: String(number).padStart(2, "0")
                                    color: AppTheme.accent
                                    font.pixelSize: AppTheme.fontSizeTitle4
                                    font.bold: true
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingXs
                                    Text {
                                        text: title
                                        color: AppTheme.textPrimary
                                        font.pixelSize: AppTheme.fontSizeBodySmall
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: subtitle
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                        Layout.fillWidth: true
                                    }
                                }
                                Text {
                                    text: status
                                    color: status === "已定稿" ? AppTheme.success : status === "待审阅" ? AppTheme.warning : AppTheme.textTertiary
                                    font.pixelSize: AppTheme.fontSizeMicro
                                }
                            }
                            MouseArea {
                                id: reviewMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: UiState.selectedChapterId = itemId
                            }
                        }
                    }
                }
            }
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.spacingLg
                    spacing: AppTheme.spacingMd
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: AppTheme.spacingXs
                            Text {
                                text: qsTr("第 ") + (root.currentChapterNumber || "—") + " 章 · " + root.chapterTitle
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeTitle3
                                font.bold: true
                            }
                            Text {
                                text: qsTr("状态由作者手动设置；临近的自动记录会合并。")
                                color: AppTheme.textTertiary
                                font.pixelSize: AppTheme.fontSizeCaption
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        DK.ComboBox {
                            id: reviewStatus
                            model: ["草稿", "待审阅", "已定稿"]
                            currentIndex: Math.max(0, model.indexOf(root.chapterStatus))
                            onActivated: root.setChapterStatus(currentText)
                            implicitHeight: 32
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: AppTheme.dividerWidth
                        color: AppTheme.outlineVariant
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: AppTheme.spacingSm
                        CompactButton {
                            objectName: "allVersionsFilter"
                            text: qsTr("全部版本")
                            primary: !versionState.importantVersionsOnly
                            onClicked: versionState.importantVersionsOnly = false
                        }
                        CompactButton {
                            objectName: "importantVersionsFilter"
                            text: qsTr("重要版本")
                            primary: versionState.importantVersionsOnly
                            onClicked: versionState.importantVersionsOnly = true
                        }
                        Item { Layout.fillWidth: true }
                        CompactButton {
                            text: qsTr("☆ 标记当前版本")
                            enabled: !!UiState.selectedChapterId
                            onClicked: root.openVersionForm("version", "")
                        }
                    }
                    ListView {
                        id: versionList
                        Layout.fillWidth: true
                        Layout.minimumHeight: 100
                        model: versionState.visibleVersions()
                        clip: true
                        spacing: AppTheme.spacingXs
                        delegate: Panel {
                            required property int index
                            required property string itemId
                            required property string title
                            required property string subtitle
                            required property string kind
                            required property var record
                            width: versionList.width
                            height: 82
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: AppTheme.spacingSm
                                spacing: AppTheme.spacingSm
                                Rectangle {
                                    Layout.preferredWidth: AppTheme.spacingSm
                                    Layout.preferredHeight: AppTheme.spacingSm
                                    radius: Math.min(AppTheme.controlRadius, height / 2)
                                    color: kind === "milestone" ? AppTheme.warning : AppTheme.accent
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingXs
                                    Text {
                                        text: (kind === "milestone" ? "☆ " : "") + title
                                        color: AppTheme.textPrimary
                                        font.pixelSize: AppTheme.fontSizeBodySmall
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: subtitle + " · " + record.wordCount + " 字"
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                GridLayout {
                                    columns: 2
                                    columnSpacing: 3
                                    rowSpacing: 3
                                    CompactButton {
                                        objectName: "nameVersion-" + itemId
                                        text: qsTr("命名")
                                        onClicked: root.openVersionForm("rename-version", itemId)
                                    }
                                    CompactButton {
                                        objectName: "restoreVersion-" + itemId
                                        text: qsTr("恢复")
                                        enabled: itemId !== versionState.versionAt(0).id
                                        opacity: enabled ? 1 : 0.45
                                        onClicked: restoreConfirmation.openFor("restore-version", itemId)
                                    }
                                    CompactButton {
                                        objectName: "selectLeftVersion-" + itemId
                                        text: qsTr("选左")
                                        primary: versionState.comparisonLeftId === itemId
                                        onClicked: versionState.selectVersionForComparison(itemId, true)
                                    }
                                    CompactButton {
                                        objectName: "selectRightVersion-" + itemId
                                        text: qsTr("选右")
                                        primary: versionState.comparisonRightId === itemId
                                        onClicked: versionState.selectVersionForComparison(itemId, false)
                                    }
                                }
                            }
                        }
                    }
                    Text {
                        visible: !!versionState.versionLoadError || versionList.count === 0
                        text: versionState.versionLoadError || (versionState.importantVersionsOnly
                              ? qsTr("还没有重要版本，可标记当前版本或给记录命名。")
                              : qsTr("编辑正文后会出现版本记录。"))
                        color: versionState.versionLoadError ? AppTheme.errorColor : AppTheme.textSecondary
                        font.pixelSize: AppTheme.fontSizeBodySmall
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }
                    CompactButton {
                        visible: !!versionState.versionLoadError
                        text: qsTr("重试")
                        onClicked: versionState.reloadVersions()
                    }
                    VersionCompare {
                        reviewState: versionState
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 120
                    }
                }
            }
        }
    }
}

