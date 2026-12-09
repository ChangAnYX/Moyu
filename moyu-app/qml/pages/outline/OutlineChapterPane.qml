pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK
import "../../presentation/WritingProjection.js" as WritingProjection

RowLayout {
    id: root
    required property var pageModel
    objectName: "outlineChapterPane"
    enum WorkspaceView { Overview, Scenes, Changes }
    enum IndexView { Expanded, Collapsed }
    property string selectedVolumeId: ""
    property var selectedChapter: ({})
    property string chapterSearchText: ""
    property int chapterVolumeFilterIndex: 0
    property var collapsedVolumes: ({})
    readonly property var volumeTitles: [qsTr("全部")].concat(
        root.pageModel.volumeRows.map(row => row.title))
    readonly property var outlineRows: WritingProjection.outlineRows(
        root.pageModel.volumeRows, root.pageModel.chapters().map(row => row.record),
        chapterSearchText, chapterVolumeFilterIndex, collapsedVolumes)
    function revealSelectedChapter() {
        const chapter = root.pageModel.chapterById(UiState.selectedChapterId)
        if (!chapter.id) return -1
        chapterSearchText = ""
        chapterVolumeFilterIndex = 0
        collapsedVolumes = Object.assign({}, collapsedVolumes, { [chapter.volume_id]: false })
        return outlineRows.findIndex(row => row.itemId === chapter.id)
    }
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() {
            chapterSearch.clear()
            root.chapterSearchText = ""
            root.chapterVolumeFilterIndex = 0
            root.collapsedVolumes = ({})
        }
    }
    property int workspaceTab: OutlineChapterPane.Overview
    function revealEvent(eventId) {
        workspaceTab = OutlineChapterPane.Changes
        changesPane.selectEvent(eventId)
    }
    property int indexView: OutlineChapterPane.Expanded
    property real _chapterListReveal: indexView === OutlineChapterPane.Expanded ? 1 : 0
    Behavior on _chapterListReveal {
        NumberAnimation { duration: DK.Theme.motionSlow; easing.type: Easing.InOutCubic }
    }
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: AppTheme.spacingMd * _chapterListReveal

    Panel {
        id: chapterListCard
        visible: root.indexView === OutlineChapterPane.Expanded || root._chapterListReveal > 0
        clip: true
        Layout.preferredWidth: Math.max(260, (root.width - 42) * 0.28) * root._chapterListReveal
        Layout.minimumWidth: 260 * root._chapterListReveal
        Layout.fillHeight: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: AppTheme.spacingLg
            spacing: AppTheme.spacingSm
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: qsTr("章节大纲")
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeTitle4
                    font.bold: true
                    Layout.fillWidth: true
                }
                CompactButton {
                    iconName: "addBold"
                    text: root.width < 1000 ? qsTr("新建") : qsTr("新建章节大纲")
                    primary: true
                    onClicked: UiState.requestForm("chapter", root.selectedVolumeId)
                }
            }
            DK.SearchField {
                id: chapterSearch
                objectName: "chapterSearch"
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                placeholderText: qsTr("搜索章节标题、内容或章节号")
                font.pixelSize: AppTheme.fontSizeBodySmall
                onTextChanged: root.chapterSearchText = text
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                DK.ComboBox {
                    id: volumePicker
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    model: root.volumeTitles
                    currentIndex: root.chapterVolumeFilterIndex
                    onActivated: root.chapterVolumeFilterIndex = index
                    borderWidth: 1
                }
                CompactButton {
                    text: qsTr("定位当前章")
                    Layout.preferredHeight: 32
                    onClicked: {
                        chapterSearch.clear();
                        const row = root.revealSelectedChapter();
                        if (row >= 0)
                            Qt.callLater(() => chapterList.positionViewAtIndex(row, ListView.Center));
                    }
                }
            }
            ListView {
                id: chapterList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: AppTheme.spacingNone
                model: root.outlineRows
                delegate: Item {
                    id: chapterRow
                    required property string itemId
                    objectName: chapterRow.itemId
                    required property string title
                    required property string kind
                    required property var record
                    readonly property bool isSection: kind === "section"
                    readonly property bool groupEnd: !!record.groupEnd
                    readonly property bool collapsedGroup: isSection && !!record.collapsed
                    readonly property bool expandedGroupEnd: !isSection && groupEnd
                    property bool dropActive: false
                    property bool dropBefore: true
                    width: chapterList.width
                    height: (isSection ? 38 : 64) + (groupEnd ? 9 : 0)
                    Rectangle {
                        id: groupRow
                        width: parent.width
                        height: parent.height - (chapterRow.groupEnd ? 9 : 0)
                        topLeftRadius: chapterRow.collapsedGroup || chapterRow.isSection ? 8 : 0
                        topRightRadius: chapterRow.collapsedGroup || chapterRow.isSection ? 8 : 0
                        bottomLeftRadius: chapterRow.collapsedGroup || chapterRow.expandedGroupEnd ? 8 : 0
                        bottomRightRadius: chapterRow.collapsedGroup || chapterRow.expandedGroupEnd ? 8 : 0
                        color: AppTheme.surfaceContainer
                        border.color: chapterRow.dropActive && chapterRow.isSection ? AppTheme.accent : AppTheme.outline
                        Rectangle {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.margins: 1
                            topLeftRadius: 8
                            topRightRadius: 8
                            bottomLeftRadius: groupRow.bottomLeftRadius
                            bottomRightRadius: groupRow.bottomRightRadius
                            color: AppTheme.surfaceContainer
                        }
                        Rectangle {
                            visible: !chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 7
                            anchors.topMargin: 3
                            anchors.bottomMargin: 3
                            radius: AppTheme.panelRadius
                            color: UiState.selectedChapterId === chapterRow.itemId ? AppTheme.accentContainer : chapterMouse.containsMouse ? AppTheme.surfaceContainerHigh : AppTheme.surfaceContainer
                            border.color: UiState.selectedChapterId === chapterRow.itemId ? AppTheme.accent : AppTheme.outline
                        }
                        RowLayout {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 7
                            DK.Icon {
                                name: chapterRow.record.collapsed ? "chevronRight" : "chevronDown"
                                color: AppTheme.textPrimary
                                size: AppTheme.iconSizeXs
                            }
                            Text {
                                text: chapterRow.title
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeBodySmall
                                font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                Layout.preferredWidth: 43
                                Layout.preferredHeight: 22
                                radius: Math.min(AppTheme.controlRadius, height / 2)
                                color: AppTheme.surfaceContainerHigh
                                border.color: AppTheme.outline
                                Text {
                                    anchors.centerIn: parent
                                    text: chapterRow.record.meta + " 章"
                                    color: AppTheme.textSecondary
                                    font.pixelSize: AppTheme.fontSizeMicro
                                }
                            }
                        }
                        RowLayout {
                            visible: !chapterRow.isSection
                            z: 2
                            anchors.fill: parent
                            anchors.leftMargin: AppTheme.spacingLg
                            anchors.rightMargin: AppTheme.spacingLg
                            spacing: 7
                            Item {
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 30
                            }
                            Text {
                                text: String(chapterRow.record.number || 0).padStart(2, "0")
                                color: AppTheme.accent
                                font.pixelSize: AppTheme.fontSizeBodySmall
                                font.bold: true
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.title
                                    color: AppTheme.textPrimary
                                    font.pixelSize: AppTheme.fontSizeBodySmall
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.record.summary || "补充章节内容与节拍"
                                    color: AppTheme.textTertiary
                                    font.pixelSize: AppTheme.fontSizeMicro
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea {
                            id: chapterMouse
                            objectName: chapterRow.isSection ? "outline-volume-toggle-" + chapterRow.itemId : "outline-chapter-" + chapterRow.itemId
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (chapterRow.isSection) {
                                    const volumeId = chapterRow.itemId;
                                    Qt.callLater(() => root.collapsedVolumes = Object.assign(
                                        {}, root.collapsedVolumes,
                                        { [volumeId]: !root.collapsedVolumes[volumeId] }));
                                } else {
                                    UiState.selectedChapterId = chapterRow.itemId;
                                }
                            }
                        }
                        DropArea {
                            anchors.fill: parent
                            keys: ["moyu/chapter"]
                            onEntered: drag => {
                                chapterRow.dropActive = true;
                                chapterRow.dropBefore = drag.y < height / 2;
                            }
                            onPositionChanged: drag => chapterRow.dropBefore = drag.y < height / 2
                            onExited: chapterRow.dropActive = false
                            onDropped: drop => {
                                const sourceId = drop.source ? drop.source.objectName : "";
                                const volumeId = chapterRow.isSection ? chapterRow.itemId : chapterRow.record.volumeId;
                                const anchorId = chapterRow.isSection ? "" : chapterRow.itemId;
                                const after = chapterRow.isSection || !chapterRow.dropBefore;
                                chapterRow.dropActive = false;
                                drop.acceptProposedAction();
                                Qt.callLater(() => root.pageModel.moveChapter(sourceId, volumeId, anchorId, after));
                            }
                        }
                        Item {
                            id: dragHandle
                            objectName: "outline-drag-handle-" + chapterRow.itemId
                            visible: !chapterRow.isSection
                            z: 4
                            x: AppTheme.spacingLg
                            y: Math.round((parent.height - height) / 2)
                            width: 18
                            height: 30
                            Drag.active: chapterDragHandler.active
                            Drag.source: chapterRow
                            Drag.keys: ["moyu/chapter"]
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2
                            Text {
                                anchors.centerIn: parent
                                text: qsTr("⠿")
                                color: chapterDragHandler.active ? AppTheme.accent : AppTheme.textTertiary
                                font.pixelSize: AppTheme.fontSizeTitle3
                            }
                            DragHandler {
                                id: chapterDragHandler
                                acceptedButtons: Qt.LeftButton
                                onActiveChanged: if (!active) {
                                    dragHandle.Drag.drop();
                                    dragHandle.x = AppTheme.spacingLg;
                                    dragHandle.y = Math.round((dragHandle.parent.height - dragHandle.height) / 2);
                                }
                            }
                        }
                        Rectangle {
                            visible: chapterRow.dropActive && !chapterRow.isSection
                            z: 3
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: AppTheme.spacingSm
                            anchors.rightMargin: AppTheme.spacingSm
                            anchors.top: chapterRow.dropBefore ? parent.top : undefined
                            anchors.bottom: chapterRow.dropBefore ? undefined : parent.bottom
                            anchors.topMargin: 1
                            anchors.bottomMargin: 1
                            height: 2
                            radius: Math.min(AppTheme.controlRadius, height / 2)
                            color: AppTheme.accent
                        }
                    }
                }
            }
        }
    }

    Panel {
        id: chapterDetailsCard
        clip: true
        Layout.fillWidth: true
        Layout.fillHeight: true
        RowLayout {
            id: chapterHeading
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: AppTheme.spacingLg
            height: 30
            spacing: AppTheme.spacingSm
            RowLayout {
                Layout.fillWidth: true
                spacing: AppTheme.spacingXs
                Text {
                    text: qsTr("第 ") + (root.selectedChapter.number || "—") + " 章 ·"
                    color: AppTheme.textPrimary; font.pixelSize: AppTheme.scaledFont(15); font.bold: true
                }
                QQC.TextField {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 27
                    text: root.selectedChapter.title || ""
                    placeholderText: qsTr("未命名")
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.scaledFont(15)
                    font.bold: true
                    leftPadding: 1; rightPadding: 1
                    background: Rectangle {
                        color: "transparent"
                        border.color: parent.activeFocus ? AppTheme.accent : "transparent"
                    }
                    onEditingFinished: root.pageModel.updateChapterField("title", text)
                }
            }
            Rectangle {
                Layout.preferredWidth: 66
                Layout.preferredHeight: 23
                radius: Math.min(AppTheme.controlRadius, height / 2)
                color: AppTheme.accentContainer
                border.color: AppTheme.accent
                Text {
                    anchors.centerIn: parent
                    text: root.pageModel.scenesForChapter(root.selectedChapter.id || "").length + " 个场景"
                    color: AppTheme.accent
                    font.pixelSize: AppTheme.fontSizeCaption
                }
            }
            CompactButton {
                iconName: root.indexView === OutlineChapterPane.Collapsed
                          ? "chevronRightMed" : "chevronLeftMed"
                text: root.indexView === OutlineChapterPane.Collapsed
                      ? qsTr("展开章节目录") : qsTr("收起章节目录")
                Layout.preferredHeight: 27
                onClicked: root.indexView = root.indexView === OutlineChapterPane.Expanded
                           ? OutlineChapterPane.Collapsed : OutlineChapterPane.Expanded
            }
        }
        DK.SegmentedControl {
            id: chapterTabs
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterHeading.bottom
            anchors.topMargin: 9
            anchors.leftMargin: AppTheme.spacingLg
            anchors.rightMargin: AppTheme.spacingLg
            height: 38
            tabHeight: 34
            model: [qsTr("章节概览"), qsTr("场景编排"), qsTr("变化记录")]
            tabObjectNamePrefix: "outlineTab-"
            currentIndex: root.workspaceTab
            onActivated: index => root.workspaceTab = index
        }
        DK.ScrollView {
            id: inspectorScroll
            scrollBarEdgeItem: chapterDetailsCard
            visible: root.workspaceTab === OutlineChapterPane.Overview
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: AppTheme.spacingLg
            anchors.rightMargin: AppTheme.spacingLg
            anchors.topMargin: AppTheme.spacingMd
            anchors.bottomMargin: AppTheme.spacingLg
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: AppTheme.spacingMd
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        spacing: 3
                        Text {
                            text: qsTr("章节概览")
                            color: AppTheme.textPrimary
                            font.pixelSize: AppTheme.fontSizeTitle3
                            font.bold: true
                        }
                        Text {
                            text: qsTr("这里只写本章发生什么，以及谁会登场。具体节奏和写作安排放在场景编排。")
                            color: AppTheme.textTertiary
                            font.pixelSize: AppTheme.fontSizeCaption
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                FieldMultiLine {
                    Layout.fillWidth: true
                    label: "章节内容"
                    value: root.selectedChapter.summary || ""
                    fieldHeight: 60
                    onEdited: (text) => root.pageModel.updateChapterField("summary", text)
                }
                Text {
                    text: qsTr("登场人物")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBodySmall
                    font.bold: true
                }
                // RowLayout {
                //     Layout.fillWidth: true
                // }
                Text {
                    Layout.fillWidth: true
                    text: root.selectedChapter.cast || "尚未设置登场人物"
                    color: AppTheme.accent
                    font.pixelSize: AppTheme.fontSizeBodySmall
                    wrapMode: Text.Wrap
                }
                CompactButton {
                    objectName: "outlineCastPicker"
                    text: qsTr("选择人物 / 临时角色")
                    Layout.preferredHeight: 32
                    Layout.fillWidth: true
                    enabled: !!root.selectedChapter.id
                    onClicked: UiState.requestCastDialog(root.selectedChapter.id)
                }
            }
        }
        OutlineScenePane {
            id: scenePane
            pageModel: root.pageModel
            visible: root.workspaceTab === OutlineChapterPane.Scenes
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.margins: AppTheme.spacingLg
            anchors.topMargin: AppTheme.spacingMd
            chapterId: root.selectedChapter.id || ""
            onRecordChange: (sceneId, beatId) => {
                root.workspaceTab = OutlineChapterPane.Changes
                changesPane.prefillLocation(sceneId, beatId)
            }
            onOpenChange: eventId => {
                root.workspaceTab = OutlineChapterPane.Changes
                changesPane.selectEvent(eventId)
            }
        }
        OutlineChangesPane {
            id: changesPane
            pageModel: root.pageModel
            visible: root.workspaceTab === OutlineChapterPane.Changes
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.margins: AppTheme.spacingLg
            anchors.topMargin: AppTheme.spacingMd
            chapterId: root.selectedChapter.id || ""
        }
    }

    Connections {
        target: UiState
        function onSourceRequested(chapterId: string, eventId: string): void {
            if (chapterId === root.selectedChapter.id) {
                root.workspaceTab = OutlineChapterPane.Changes
                changesPane.selectEvent(eventId)
            }
        }
    }
}

