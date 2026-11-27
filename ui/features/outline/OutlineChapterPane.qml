pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

RowLayout {
    id: root
    objectName: "outlineChapterPane"
    property string selectedVolumeId: ""
    property var selectedChapter: ({})
    property int workspaceTab: 0
    property bool indexCollapsed: false
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Appearance.sectionSpacing

    QPanel {
        visible: !root.indexCollapsed
        Layout.preferredWidth: Math.max(260, (root.width - 42) * 0.35)
        Layout.minimumWidth: 260
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Appearance.panelPadding
            spacing: Appearance.controlSpacing
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "章节大纲"
                    color: Appearance.text
                    font.pixelSize: 13
                    font.bold: true
                    Layout.fillWidth: true
                }
                QButton {
                    text: root.width < 1000 ? "＋ 新建" : "＋ 新建章节大纲"
                    compact: true
                    primary: true
                    onClicked: AppController.requestForm("chapter", root.selectedVolumeId)
                }
            }
            QTextField {
                id: chapterSearch
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                placeholderText: "搜索章节标题、内容或章节号"
                color: Appearance.text
                placeholderTextColor: Appearance.dim
                font.pixelSize: 11
                onTextChanged: AppController.setChapterSearch(text)
                background: Rectangle {
                    radius: Appearance.controlRadius
                    color: Appearance.inputBackground
                    border.color: chapterSearch.activeFocus ? Appearance.blue : Appearance.borderStrong
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                QComboBox {
                    id: volumePicker
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    model: AppController.volumeTitles
                    currentIndex: AppController.chapterVolumeFilterIndex
                    onActivated: AppController.setChapterVolumeFilter(currentText)
                }
                QButton {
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
                        color: Appearance.panelRaised
                        border.color: chapterRow.dropActive && chapterRow.isSection ? Appearance.blue : Appearance.borderStrong
                        Rectangle {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.margins: 1
                            topLeftRadius: 8
                            topRightRadius: 8
                            bottomLeftRadius: groupRow.bottomLeftRadius
                            bottomRightRadius: groupRow.bottomRightRadius
                            color: Appearance.panelRaised
                        }
                        Rectangle {
                            visible: !chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 7
                            anchors.topMargin: 3
                            anchors.bottomMargin: 3
                            radius: Appearance.controlRadius
                            color: AppController.selectedChapterId === chapterRow.itemId ? Appearance.selection : chapterMouse.containsMouse ? Appearance.panelHover : Appearance.panelRaised
                            border.color: AppController.selectedChapterId === chapterRow.itemId ? Appearance.selectionBorder : Appearance.borderStrong
                        }
                        RowLayout {
                            visible: chapterRow.isSection
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 7
                            Text {
                                text: chapterRow.record.collapsed ? "▸" : "▾"
                                color: Appearance.text
                                font.pixelSize: 11
                            }
                            Text {
                                text: chapterRow.title
                                color: Appearance.text
                                font.pixelSize: 11
                                font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                Layout.preferredWidth: 43
                                Layout.preferredHeight: 22
                                radius: Appearance.badgeRadius
                                color: Appearance.panelHover
                                border.color: Appearance.borderStrong
                                Text {
                                    anchors.centerIn: parent
                                    text: chapterRow.record.meta + " 章"
                                    color: Appearance.muted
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
                                color: Appearance.blue
                                font.pixelSize: 11
                                font.bold: true
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.title
                                    color: Appearance.text
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: chapterRow.record.summary || "补充章节内容与节拍"
                                    color: Appearance.dim
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                }
                            }
                            QComboBox {
                                objectName: "chapterVolumePicker-" + chapterRow.itemId
                                visible: root.width >= 1050
                                Layout.preferredWidth: 83
                                Layout.preferredHeight: 26
                                model: AppController.volumes()
                                textRole: "title"
                                currentIndex: AppController.volumeIndexById(chapterRow.record.volumeId || "")
                                onActivated: index => AppController.moveChapter(chapterRow.itemId,
                                                                               AppController.volumeAt(index).id, "", true)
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
                            x: Appearance.panelPadding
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
                                color: chapterDragHandler.active ? Appearance.blue : Appearance.dim
                                font.pixelSize: 14
                            }
                            DragHandler {
                                id: chapterDragHandler
                                acceptedButtons: Qt.LeftButton
                                onActiveChanged: if (!active) {
                                    dragHandle.Drag.drop();
                                    dragHandle.x = Appearance.panelPadding;
                                    dragHandle.y = Math.round((dragHandle.parent.height - dragHandle.height) / 2);
                                }
                            }
                        }
                        Rectangle {
                            visible: chapterRow.dropActive && !chapterRow.isSection
                            z: 3
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Appearance.controlSpacing
                            anchors.rightMargin: Appearance.controlSpacing
                            anchors.top: chapterRow.dropBefore ? parent.top : undefined
                            anchors.bottom: chapterRow.dropBefore ? undefined : parent.bottom
                            anchors.topMargin: 1
                            anchors.bottomMargin: 1
                            height: 2
                            radius: Appearance.lineRadius
                            color: Appearance.blue
                        }
                    }
                }
            }
        }
    }

    QPanel {
        Layout.fillWidth: true
        Layout.fillHeight: true
        RowLayout {
            id: chapterHeading
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Appearance.panelPadding
            height: 30
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: "第 " + (root.selectedChapter.number || "—") + " 章 ·"
                    color: Appearance.text; font.pixelSize: 15; font.bold: true
                }
                QTextField {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 27
                    text: root.selectedChapter.title || ""
                    placeholderText: "未命名"
                    color: Appearance.text
                    font.pixelSize: 15
                    font.bold: true
                    leftPadding: 1; rightPadding: 1
                    background: Rectangle {
                        color: "transparent"
                        border.color: parent.activeFocus ? Appearance.blue : "transparent"
                    }
                    onEditingFinished: AppController.updateChapterField("title", text)
                }
            }
            QComboBox {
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
                radius: Appearance.badgeRadius
                color: Appearance.blueWash
                border.color: Appearance.selectionBorder
                Text {
                    anchors.centerIn: parent
                    text: AppController.scenesForChapter(root.selectedChapter.id || "").length + " 个场景"
                    color: Appearance.accentText
                    font.pixelSize: 10
                }
            }
            QButton {
                text: root.indexCollapsed ? "展开章节目录" : "收起章节目录"
                compact: true
                Layout.preferredHeight: 27
                onClicked: root.indexCollapsed = !root.indexCollapsed
            }
        }
        Rectangle {
            id: chapterTabs
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterHeading.bottom
            anchors.topMargin: 9
            anchors.leftMargin: Appearance.panelPadding
            anchors.rightMargin: Appearance.panelPadding
            height: 39
            radius: 6
            color: "#202a33"
            border.color: "#3d4d58"
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 4
                spacing: 4
            Repeater {
                model: ["章节概览", "场景编排", "变化记录"]
                delegate: Rectangle {
                    required property int index
                    required property string modelData
                    objectName: "outlineTab-" + index
                    width: tabLabel.implicitWidth + 22
                    height: 30
                    radius: 5
                    color: root.workspaceTab === index ? "#38546a" : "transparent"
                    Text {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: root.workspaceTab === parent.index ? Appearance.text : Appearance.muted
                        font.pixelSize: 11
                        font.bold: root.workspaceTab === parent.index
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.workspaceTab = parent.index
                    }
                }
            }
            }
        }
        QScrollView {
            id: inspectorScroll
            visible: root.workspaceTab === 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: chapterTabs.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: Appearance.panelPadding
            anchors.rightMargin: Appearance.panelPadding
            anchors.topMargin: 12
            anchors.bottomMargin: Appearance.panelPadding
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: Appearance.sectionSpacing
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        spacing: 3
                        Text {
                            text: "章节概览"
                            color: Appearance.text
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            text: "这里只写本章发生什么，以及谁会登场。具体节奏和写作安排放在场景编排。"
                            color: Appearance.dim
                            font.pixelSize: 10
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                QField {
                    Layout.fillWidth: true
                    label: "章节内容"
                    value: root.selectedChapter.summary || ""
                    multiline: true
                    fieldHeight: 60
                    onEdited: (text) => AppController.updateChapterField("summary", text)
                }
                Text {
                    text: "登场人物"
                    color: Appearance.muted
                    font.pixelSize: 11
                    font.bold: true
                }
                // RowLayout {
                //     Layout.fillWidth: true
                // }
                Text {
                    Layout.fillWidth: true
                    text: root.selectedChapter.cast || "尚未设置登场人物"
                    color: Appearance.accentText
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
                QButton {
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
            anchors.margins: Appearance.panelPadding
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
            anchors.margins: Appearance.panelPadding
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
