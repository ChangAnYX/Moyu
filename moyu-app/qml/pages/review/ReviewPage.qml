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
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing
        RowLayout {
            visible: root.chapterLoadError !== "" || root.chapterSaveError !== ""
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: root.chapterSaveError || root.chapterLoadError
                color: AppTheme.dangerText
                wrapMode: Text.Wrap
            }
            DK.Button { visible: root.chapterLoadError !== "";
                text: qsTr("重试"); onClicked: root.reloadChapters() }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: qsTr("WORKFLOW / 05")
                title: qsTr("审阅")
                description: qsTr("章节状态、重要版本与正文对比。")
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Button {
                iconName: "readingMode"
                text: qsTr("阅读当前章")
                onClicked: UiState.requestReader(UiState.selectedChapterId)
                Layout.alignment: Qt.AlignBottom
            }
            DK.Button {
                objectName: "compareLatestVersions"
                text: qsTr("⇄ 比较最近版本")
                primary: true
                enabled: versionState.selectedVersionCount >= 2
                opacity: enabled ? 1 : 0.5
                onClicked: versionState.compareLatestVersions()
                Layout.alignment: Qt.AlignBottom
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: AppTheme.sectionSpacing
            Repeater {
                model: [
                    {
                        title: "草稿",
                        count: root.draftCount,
                        color: AppTheme.blue
                    },
                    {
                        title: "待审阅",
                        count: root.reviewCount,
                        color: AppTheme.amber
                    },
                    {
                        title: "已定稿",
                        count: root.finalCount,
                        color: AppTheme.mint
                    },
                    {
                        title: "版本记录",
                        count: versionState.versionCount,
                        color: AppTheme.violet
                    }
                ]
                delegate: Panel {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: AppTheme.panelPadding
                        spacing: 1
                        Text {
                            text: modelData.count
                            color: modelData.color
                            font.pixelSize: 21
                            font.bold: true
                        }
                        Text {
                            text: modelData.title
                            color: AppTheme.muted
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.sectionSpacing
            Panel {
                Layout.preferredWidth: Math.max(280, (root.width - 46) * 0.35)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.sectionSpacing
                    RowLayout {
                        Text {
                            text: qsTr("章节进度")
                            color: AppTheme.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: root.chapterCount + " 章"
                            color: AppTheme.dim
                            font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: reviewChapters
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: root.chapters()
                        clip: true
                        spacing: 5
                        delegate: Rectangle {
                            required property string itemId
                            required property string title
                            required property string subtitle
                            required property int number
                            required property string status
                            width: reviewChapters.width
                            height: 64
                            radius: AppTheme.panelRadius
                            color: itemId === UiState.selectedChapterId ? AppTheme.blueWash : reviewMouse.containsMouse ? AppTheme.panelRaised : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 10
                                Text {
                                    text: String(number).padStart(2, "0")
                                    color: AppTheme.blue
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        text: title
                                        color: AppTheme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: subtitle
                                        color: AppTheme.dim
                                        font.pixelSize: 9
                                        Layout.fillWidth: true
                                    }
                                }
                                Text {
                                    text: status
                                    color: status === "已定稿" ? AppTheme.mint : status === "待审阅" ? AppTheme.amber : AppTheme.dim
                                    font.pixelSize: 9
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
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: qsTr("第 ") + (root.currentChapterNumber || "—") + " 章 · " + root.chapterTitle
                                color: AppTheme.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: qsTr("状态由作者手动设置；临近的自动记录会合并。")
                                color: AppTheme.dim
                                font.pixelSize: 10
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
                            implicitWidth: 112
                            implicitHeight: 32
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: AppTheme.border
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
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
                        Layout.preferredHeight: 190
                        Layout.minimumHeight: 100
                        model: versionState.visibleVersions()
                        clip: true
                        spacing: 4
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
                                anchors.margins: 8
                                spacing: 7
                                Rectangle {
                                    Layout.preferredWidth: 8
                                    Layout.preferredHeight: 8
                                    radius: Math.min(AppTheme.controlRadius, height / 2)
                                    color: kind === "milestone" ? AppTheme.amber : AppTheme.blue
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 50
                                    spacing: 4
                                    Text {
                                        text: (kind === "milestone" ? "☆ " : "") + title
                                        color: AppTheme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: subtitle + " · " + record.wordCount + " 字"
                                        color: AppTheme.dim
                                        font.pixelSize: 9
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
                        color: versionState.versionLoadError ? AppTheme.dangerText : AppTheme.muted
                        font.pixelSize: 11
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

