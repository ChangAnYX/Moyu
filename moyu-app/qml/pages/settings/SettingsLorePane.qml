import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
RowLayout {
    id: root
    property string selectedLoreId: "s1"
    property string worldFilter: "全部"
    property bool progression: false
    signal relationshipRequested(string id)
    property var selectedLore: AppController.loreById(selectedLoreId)
    onSelectedLoreIdChanged: selectedLore = AppController.loreById(selectedLoreId)
    onWorldFilterChanged: AppController.setLoreCategory(worldFilter)
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 11

    Rectangle {
        Layout.preferredWidth: Math.max(230, root.width * 0.36)
        Layout.minimumWidth: 230
        Layout.fillHeight: true
        radius: 13
        color: DK.Theme.panel
        border.color: DK.Theme.border
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 13
            spacing: 0
            Text { text: "世界设定索引"; color: DK.Theme.text; font.pixelSize: 13; font.bold: true }
            Text {
                Layout.topMargin: 2
                text: "地点、势力、规则与技术"
                color: DK.Theme.dim; font.pixelSize: 10
            }
            DK.TextField {
                id: loreSearch
                Layout.fillWidth: true
                Layout.preferredHeight: 39
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                placeholderText: "搜索设定"
                color: DK.Theme.text
                placeholderTextColor: DK.Theme.dim
                font.pixelSize: 11
                onTextChanged: AppController.setLoreSearch(text)
                background: Rectangle {
                    radius: 8
                    color: DK.Theme.inputBackground
                    border.color: loreSearch.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong
                }
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(24, childrenRect.height)
                Layout.bottomMargin: 8
                spacing: 5
                Repeater {
                    model: Object.keys(AppController.loreCategoryCounts)
                        .filter(category => category === "全部" || AppController.loreCategoryCounts[category] > 0)
                    delegate: QQC.Button {
                        id: filterButton
                        required property string modelData
                        text: modelData + " " + (AppController.loreCategoryCounts[modelData] || 0)
                        implicitHeight: 24
                        implicitWidth: Math.max(40, contentItem.implicitWidth + 14)
                        onClicked: root.worldFilter = modelData
                        contentItem: Text {
                            text: filterButton.text
                            color: root.worldFilter === filterButton.modelData ? "#9dccff" : DK.Theme.muted
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 12
                            color: root.worldFilter === filterButton.modelData ? DK.Theme.blueWash : DK.Theme.panelHover
                            border.color: root.worldFilter === filterButton.modelData ? "#4b6f93" : DK.Theme.borderStrong
                        }
                    }
                }
            }
            ListView {
                id: worldList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: AppController.filteredLore()
                delegate: Rectangle {
                    id: worldRow
                    required property string itemId
                    required property string title
                    required property string subtitle
                    required property string body
                    required property var record
                    width: worldList.width
                    height: 58
                    radius: 9
                    color: root.selectedLoreId === itemId ? DK.Theme.selection
                           : rowMouse.containsMouse ? DK.Theme.panelHover : "transparent"
                    border.color: root.selectedLoreId === itemId ? DK.Theme.selectionBorder : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 9
                        Rectangle {
                            Layout.preferredWidth: 31
                            Layout.preferredHeight: 31
                            radius: 9
                            color: "#33445a"
                            Text {
                                anchors.centerIn: parent
                                text: worldRow.record.icon || "◇"
                                color: DK.Theme.accentText
                                font.pixelSize: 15
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.title
                                color: DK.Theme.text; font.pixelSize: 11; font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.subtitle + " · " + AppController.storyEvents("lore", worldRow.itemId).length + " 次已确认变化"
                                color: DK.Theme.dim; font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedLoreId = worldRow.itemId
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 13
        color: DK.Theme.panel
        border.color: DK.Theme.border
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 13
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 13
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text {
                        text: "WORLD / " + (root.selectedLore.subtitle || "设定").toUpperCase()
                        color: DK.Theme.blue; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1
                    }
                    Text {
                        text: root.selectedLore.title || "选择设定"
                        color: DK.Theme.text; font.pixelSize: 18; font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "起点资料与已确认变化分开保存；进程按故事位置解析。"
                        color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                    }
                }
                DK.Button {
                    text: "查看关系图 →"; compact: true
                    enabled: root.selectedLoreId !== ""
                    onClicked: root.relationshipRequested(root.selectedLoreId)
                }
                DK.Button {
                    text: "删除"; compact: true
                    enabled: root.selectedLoreId !== ""
                    onClicked: AppController.requestConfirm("remove-lore", root.selectedLoreId)
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#40515a" }
            DK.UnderlineTabBar {
                Layout.fillWidth: true
                Layout.preferredHeight: 45
                Layout.bottomMargin: 10
                model: ["初始设定", "设定进程"]
                currentIndex: root.progression
                onActivated: index => root.progression = index === 1
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                LoreProgressionPane {
                    anchors.fill: parent
                    visible: root.progression
                    loreId: root.selectedLoreId
                    onRelationshipRequested: id => root.relationshipRequested(id)
                }
                DK.ScrollView {
                    visible: !root.progression
                    anchors.fill: parent
                    clip: true
                    contentWidth: availableWidth
                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        spacing: 13
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: baselineNote.implicitHeight + 18
                            color: "#293b3b"
                            Rectangle { width: 2; height: parent.height; color: "#81afa0" }
                            Text {
                                id: baselineNote
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 9
                                text: "故事起点　这里保留最初设定；故事中的变化请在章节大纲确认，不覆盖起点。"
                                color: "#bcd3c9"; font.pixelSize: 10; wrapMode: Text.Wrap
                            }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 13
                            DK.Field {
                                Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "设定名称"; value: root.selectedLore.title || ""
                                onEdited: {
                                    AppController.updateLoreField(root.selectedLoreId, "name", text)
                                    root.selectedLore = AppController.loreById(root.selectedLoreId)
                                }
                            }
                            DK.Field {
                                Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "分类 / 类型"; value: root.selectedLore.subtitle || ""
                                onEdited: {
                                    AppController.updateLoreField(root.selectedLoreId, "category", text)
                                    root.selectedLore = AppController.loreById(root.selectedLoreId)
                                }
                            }
                            DK.Field {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "初始状态"; value: root.selectedLore.initialState || ""
                                placeholder: "故事开始时：开放、封闭、稳定……"
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "initialState", text)
                            }
                            DK.Field {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "核心概述"; value: root.selectedLore.body || ""
                                multiline: true; fieldHeight: 150
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "description", text)
                            }
                            DK.Field {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "规则与适用条件"; value: root.selectedLore.rule || ""
                                placeholder: "什么时候生效？范围、条件和例外是什么？"
                                multiline: true; fieldHeight: 100
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "rule", text)
                            }
                            DK.Field {
                                Layout.fillWidth: true; dense: true
                                label: "限制 / 代价"; value: root.selectedLore.limits || ""
                                multiline: true; fieldHeight: 95
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "limits", text)
                            }
                            DK.Field {
                                Layout.fillWidth: true; dense: true
                                label: "故事表现 / 线索"; value: root.selectedLore.examples || ""
                                multiline: true; fieldHeight: 95
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "examples", text)
                            }
                            DK.Field {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "作者备注"; value: root.selectedLore.authorNotes || ""
                                multiline: true; fieldHeight: 90
                                onEdited: AppController.updateLoreField(root.selectedLoreId, "authorNotes", text)
                            }
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: AppController
        function onStoryRevisionChanged(): void {
            root.selectedLore = AppController.loreById(root.selectedLoreId)
        }
    }
}

