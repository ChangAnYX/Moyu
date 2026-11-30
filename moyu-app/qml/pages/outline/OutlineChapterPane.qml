pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
RowLayout {
    id: root
    objectName: "outlineChapterPane"
    property string selectedVolumeId: ""
    property var selectedChapter: ({})
    property int workspaceTab: 0
    property bool indexCollapsed: false
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: DK.Theme.sectionSpacing

    DK.Panel {
        visible: !root.indexCollapsed
        Layout.preferredWidth: Math.max(260, (root.width - 42) * 0.35)
        Layout.minimumWidth: 260
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: DK.Theme.panelPadding
            spacing: DK.Theme.controlSpacing
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "章节大纲"
                    color: DK.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                    Layout.fillWidth: true
                }
                DK.Button {
                    text: root.width < 1000 ? "＋ 新建" : "＋ 新建章节大纲"
                    compact: true
                    primary: true
                    onClicked: AppController.requestForm("chapter", root.selectedVolumeId)
                }
            }
            DK.TextField {
                id: chapterSearch
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                placeholderText: "搜索章节标题、内容或章节号"
                color: DK.Theme.text
                placeholderTextColor: DK.Theme.dim
                font.pixelSize: 11
                onTextChanged: AppController.setChapterSearch(text)
                background: Rectangle {
                    radius: DK.Theme.controlRadius
                    color: DK.Theme.inputBackground
                    border.color: chapterSearch.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                DK.ComboBox {
                    id: volumePicker
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    model: AppController.volumeTitles
                    currentIndex: AppController.chapterVolumeFilterIndex
                    onActivated: AppController.setChapterVolumeFilter(currentText)
                }
                DK.Button {
                    text: "定位当前章"
                    Layout.preferredHeight: 32
                    compact: true
                    onClicked: {
                        chapterSearch.clear();
                        const row = AppController.revealSelectedChapterInOutline();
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
                spacing: 0
                model: AppController.outlineRows()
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
                        color: DK.Theme.panelRaised
                        border.color: chapterRow.dropActive && chapterRow.isSection ? DK.Theme.blue : DK.Theme.borderStrong
                        Rectangle {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.margins: 1
                            topLeftRadius: 8
                            topRightRadius: 8
                            bottomLeftRadius: groupRow.bottomLeftRadius
                            bottomRightRadius: groupRow.bottomRightRadius
                            color: DK.Theme.panelRaised
                        }
                        Rectangle {
                            visible: !chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 7
                            anchors.topMargin: 3
                            anchors.bottomMargin: 3
                            radius: DK.Theme.controlRadius
                            color: AppController.selectedChapterId === chapterRow.itemId ? DK.Theme.selection : chapterMouse.containsMouse ? DK.Theme.panelHover : DK.Theme.panelRaised
                            border.color: AppController.selectedChapterId === chapterRow.itemId ? DK.Theme.selectionBorder : DK.Theme.borderStrong
                        }
                        RowLayout {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 7
                            Text {
                                text: chapterRow.record.collapsed ? "▸" : "▾"
                                color: DK.Theme.text
                                font.pixelSize: 11
                            }
                            Text {
                                text: chapterRow.title
                                color: DK.Theme.text
                                font.pixelSize: 11
                                font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                Layout.preferredWidth: 43
                                Layout.preferredHeight: 22
                                radius: DK.Theme.badgeRadius
                                color: DK.Theme.panelHover
                                border.color: DK.Theme.borderStrong
                                Text {
                                    anchors.centerIn: parent
                                    text: chapterRow.record.meta + " 章"
                                    color: DK.Theme.muted
                                    font.pixelSize: 9
                                }
                            }
                        }
                        RowLayout {
                            visible: !chapterRow.isSection
                            z: 2
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 7
                            Item {
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 30
                            }
                            Text {
                                text: String(chapterRow.record.number || 0).padStart(2, "0")
                                color: DK.Theme.blue
                                font.pixelSize: 11
                                font.bold: true
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.title
                                    color: DK.Theme.text
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.record.summary || "补充章节内容与节拍"
                                    color: DK.Theme.dim
                                    font.pixelSize: 9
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
                                    Qt.callLater(() => AppController.toggleVolumeCollapsed(volumeId));
                                } else {
                                    AppController.selectedChapterId = chapterRow.itemId;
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
                                Qt.callLater(() => AppController.moveChapter(sourceId, volumeId, anchorId, after));
                            }
                        }
                        Item {
                            id: dragHandle
                            objectName: "outline-drag-handle-" + chapterRow.itemId
                            visible: !chapterRow.isSection
                            z: 4
                            x: DK.Theme.panelPadding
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
                                text: "⠿"
                                color: chapterDragHandler.active ? DK.Theme.blue : DK.Theme.dim
                                font.pixelSize: 14
                            }
                            DragHandler {
                                id: chapterDragHandler
                                acceptedButtons: Qt.LeftButton
                                onActiveChanged: if (!active) {
                                    dragHandle.Drag.drop();
                                    dragHandle.x = DK.Theme.panelPadding;
                                    dragHandle.y = Math.round((dragHandle.parent.height - dragHandle.height) / 2);
                                }
                            }
                        }
                        Rectangle {
                            visible: chapterRow.dropActive && !chapterRow.isSection
                            z: 3
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: DK.Theme.controlSpacing
                            anchors.rightMargin: DK.Theme.controlSpacing
                            anchors.top: chapterRow.dropBefore ? parent.top : undefined
                            anchors.bottom: chapterRow.dropBefore ? undefined : parent.bottom
                            anchors.topMargin: 1
                            anchors.bottomMargin: 1
                            height: 2
                            radius: DK.Theme.lineRadius
                            color: DK.Theme.blue
                        }
                    }
                }
            }
        }
    }

    DK.Panel {
        Layout.fillWidth: true
        Layout.fillHeight: true
        RowLayout {
            id: chapterHeading
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: DK.Theme.panelPadding
            height: 30
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: "第 " + (root.selectedChapter.number || "—") + " 章 ·"
                    color: DK.Theme.text; font.pixelSize: 15; font.bold: true
                }
                DK.TextField {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 27
                    text: root.selectedChapter.title || ""
                    placeholderText: "未命名"
                    color: DK.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                    leftPadding: 1; rightPadding: 1
                    background: Rectangle {
                        color: "transparent"
                        border.color: parent.activeFocus ? DK.Theme.blue : "transparent"
                    }
                    onEditingFinished: AppController.updateChapterField("title", text)
                }
            }
            DK.ComboBox {
                id: chapterVolumePicker
                objectName: "chapterVolumePicker"
                Layout.preferredWidth: 116
                Layout.preferredHeight: 27
                enabled: !!root.selectedChapter.id
                model: AppController.volumes()
                textRole: "title"
                currentIndex: AppController.volumeIndexById(root.selectedChapter.volumeId || "")
                onActivated: index => AppController.moveChapter(AppController.selectedChapterId,
                                                               AppController.volumeAt(index).id, "", true)
            }
            Rectangle {
                Layout.preferredWidth: 66
                Layout.preferredHeight: 23
                radius: DK.Theme.badgeRadius
                color: DK.Theme.blueWash
                border.color: DK.Theme.selectionBorder
                Text {
                    anchors.centerIn: parent
                    text: AppController.scenesForChapter(root.selectedChapter.id || "").length + " 个场景"
                    color: DK.Theme.accentText
                    font.pixelSize: 10
                }
            }
            DK.Button {
                text: root.indexCollapsed ? "展开章节目录" : "收起章节目录"
                compact: true
                Layout.preferredHeight: 27
                onClicked: root.indexCollapsed = !root.indexCollapsed
            }
        }
        DK.SegmentedControl {
            id: chapterTabs
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterHeading.bottom
            anchors.topMargin: 9
            anchors.leftMargin: DK.Theme.panelPadding
            anchors.rightMargin: DK.Theme.panelPadding
            height: 39
            tabHeight: 30
            model: ["章节概览", "场景编排", "变化记录"]
            tabObjectNamePrefix: "outlineTab-"
            currentIndex: root.workspaceTab
            onActivated: index => root.workspaceTab = index
        }
        DK.ScrollView {
            id: inspectorScroll
            visible: root.workspaceTab === 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: DK.Theme.panelPadding
            anchors.rightMargin: DK.Theme.panelPadding
            anchors.topMargin: 12
            anchors.bottomMargin: DK.Theme.panelPadding
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: DK.Theme.sectionSpacing
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        spacing: 3
                        Text {
                            text: "章节概览"
                            color: DK.Theme.text
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            text: "这里只写本章发生什么，以及谁会登场。具体节奏和写作安排放在场景编排。"
                            color: DK.Theme.dim
                            font.pixelSize: 10
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                DK.Field {
                    Layout.fillWidth: true
                    label: "章节内容"
                    value: root.selectedChapter.summary || ""
                    multiline: true
                    fieldHeight: 60
                    onEdited: (text) => AppController.updateChapterField("summary", text)
                }
                Text {
                    text: "登场人物"
                    color: DK.Theme.muted
                    font.pixelSize: 11
                    font.bold: true
                }
                // RowLayout {
                //     Layout.fillWidth: true
                // }
                Text {
                    Layout.fillWidth: true
                    text: root.selectedChapter.cast || "尚未设置登场人物"
                    color: DK.Theme.accentText
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
                DK.Button {
                    objectName: "outlineCastPicker"
                    text: "选择人物 / 临时角色"
                    Layout.preferredHeight: 32
                    Layout.fillWidth: true
                    compact: true
                    enabled: !!root.selectedChapter.id
                    onClicked: AppController.requestCastDialog(root.selectedChapter.id)
                }
            }
        }
        OutlineScenePane {
            id: scenePane
            visible: root.workspaceTab === 1
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.margins: DK.Theme.panelPadding
            anchors.topMargin: 12
            chapterId: root.selectedChapter.id || ""
            onRecordChange: (sceneId, beatId) => {
                root.workspaceTab = 2
                changesPane.prefillLocation(sceneId, beatId)
            }
            onOpenChange: eventId => {
                root.workspaceTab = 2
                changesPane.selectEvent(eventId)
            }
        }
        OutlineChangesPane {
            id: changesPane
            visible: root.workspaceTab === 2
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.margins: DK.Theme.panelPadding
            anchors.topMargin: 12
            chapterId: root.selectedChapter.id || ""
        }
    }
    Connections {
        target: AppController
        function onOutlineRevealReady(row: int): void {
            if (row >= 0)
                chapterList.positionViewAtIndex(row, ListView.Center);
        }
        function onSourceRequested(chapterId: string, eventId: string): void {
            if (chapterId === root.selectedChapter.id) {
                root.workspaceTab = 2
                changesPane.selectEvent(eventId)
            }
        }
    }
}

