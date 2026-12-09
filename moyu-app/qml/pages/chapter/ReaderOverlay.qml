import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimSoft
    id: root
    required property var catalog
    property var chapter: ({})
    property var volumeRows: []
    property var chapterRows: []
    property string loadError: ""
    property int readingFontSize: 18

    parent: QQC.Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : AppTheme.spacingNone
    height: parent ? parent.height : AppTheme.spacingNone
    modal: true
    focus: true
    padding: AppTheme.spacingNone
    closePolicy: QQC.Popup.CloseOnEscape
    background: Rectangle { color: AppTheme.surface }

    function openFor(): void {
        readingFontSize = 18;
        reload()
        open();
        readingScroll.contentItem.contentY = 0;
    }
    function reload() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "sort_order"], sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "volume_id", "sort_order"] }).rows
            volumeRows = volumes
            chapterRows = chapters
            reloadChapter()
        } catch (error) { loadError = ApiUtils.userMessage(error, qsTr("加载阅读内容失败")) }
    }
    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }
    function reloadChapter() {
        if (!UiState.readerChapterId) { chapter = ({}); return }
        try {
            const row = EntityAPI.get("chapters", UiState.readerChapterId,
                { project_id: UiState.currentProjectId })
            chapter = Object.assign({}, row, {
                number: orderedChapters().findIndex(item => item.id === row.id) + 1
            })
            loadError = ""
        } catch (error) { loadError = ApiUtils.userMessage(error, qsTr("加载阅读内容失败")) }
    }
    function stepReader(direction) {
        const order = orderedChapters()
        const index = order.findIndex(row => row.id === UiState.readerChapterId)
        const next = order[index + direction]
        if (!next) return false
        UiState.readerChapterId = next.id
        return true
    }
    Connections {
        target: UiState
        function onReaderChapterIdChanged(): void {
            root.reloadChapter()
            readingScroll.contentItem.contentY = 0
        }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (root.visible && ["chapters", "volumes"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.reload()
        }
    }

    contentItem: ColumnLayout {
        spacing: AppTheme.spacingNone
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.leftMargin: AppTheme.spacingXl
            Layout.rightMargin: AppTheme.spacingXl
            spacing: AppTheme.spacingSm
            Text {
                text: root.catalog.projectTitle + " · 沉浸阅读"
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeTitle3
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton { text: qsTr("A−"); onClicked: root.readingFontSize = Math.max(14, root.readingFontSize - 1) }
            CompactButton { text: qsTr("A+"); onClicked: root.readingFontSize = Math.min(28, root.readingFontSize + 1) }
            CompactButton { text: qsTr("退出阅读"); onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        RowLayout {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.loadError; color: AppTheme.errorColor; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }
        DK.ScrollView {
            id: readingScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            ColumnLayout {
                width: Math.min(850, Math.max(0, readingScroll.availableWidth - 80))
                x: Math.max(30, (readingScroll.availableWidth - width) / 2)
                spacing: AppTheme.spacingXl
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: AppTheme.spacingXl + AppTheme.spacingXl
                    text: qsTr("第 ") + (root.chapter.number || "—") + " 章 · " + (root.chapter.title || "未命名")
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeHeadline
                    font.bold: true
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: root.chapter.body || "（待写）"
                    textFormat: Text.PlainText
                    color: AppTheme.textPrimary
                    font.pixelSize: root.readingFontSize
                    lineHeight: 1.7
                    wrapMode: Text.Wrap
                }
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.leftMargin: AppTheme.spacingXl
            Layout.rightMargin: AppTheme.spacingXl
            CompactButton { iconName: "chevronLeft"; text: qsTr("上一章"); onClicked: root.stepReader(-1) }
            Item { Layout.fillWidth: true }
            Text { text: String(root.readingFontSize) + " px"; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeBodySmall }
            Item { Layout.fillWidth: true }
            CompactButton { iconName: "chevronRight"; iconOnRight: true; text: qsTr("下一章"); onClicked: root.stepReader(1) }
        }
    }
}

