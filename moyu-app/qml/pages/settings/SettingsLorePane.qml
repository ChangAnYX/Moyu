import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/StoryLists.js" as StoryLists

RowLayout {
    id: root
    required property var pageModel
    objectName: "settingsLorePane"
    enum View { Initial, Progression }
    property string selectedLoreId: "s1"
    property string worldFilter: qsTr("全部")
    property string loreSearchText: ""
    readonly property var categoryCounts: StoryLists.loreCategoryCounts(root.pageModel.loreRows)
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() {
            loreSearch.clear()
            root.loreSearchText = ""
            root.worldFilter = qsTr("全部")
        }
    }
    property int viewIndex: SettingsLorePane.Initial
    signal viewRequested(int view)
    signal relationshipRequested(string id)
    readonly property var selectedLore: root.pageModel.loreById(selectedLoreId)
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 11

    Panel {
        Layout.preferredWidth: Math.max(230, root.width * 0.25)
        Layout.minimumWidth: 230
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8
            RowLayout {
                Text { text: qsTr("世界设定索引"); color: AppTheme.text; font.pixelSize: 13; font.bold: true }
                Item { Layout.fillWidth: true }
                DK.Button {
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignRight
                    iconName: "add"
                    text: qsTr("新建设定")
                    primary: true
                    onClicked: UiState.requestForm("lore", "")
                }
            }

            DK.SearchField {
                id: loreSearch
                Layout.fillWidth: true
                Layout.preferredHeight: 39
                placeholderText: qsTr("搜索设定名称")
                font.pixelSize: 11
                onTextChanged: root.loreSearchText = text
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(24, childrenRect.height)
                spacing: 5
                Repeater {
                    model: Object.keys(root.categoryCounts)
                        .filter(category => category === "全部" || root.categoryCounts[category] > 0)
                    delegate: QQC.Button {
                        id: filterButton
                        required property string modelData
                        text: modelData + " " + (root.categoryCounts[modelData] || 0)
                        implicitHeight: 24
                        implicitWidth: Math.max(40, contentItem.implicitWidth + 14)
                        onClicked: root.worldFilter = modelData
                        contentItem: Text {
                            text: filterButton.text
                            color: root.worldFilter === filterButton.modelData ? "#9dccff" : AppTheme.muted
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 12
                            color: root.worldFilter === filterButton.modelData ? AppTheme.blueWash : AppTheme.panelHover
                            border.color: root.worldFilter === filterButton.modelData ? "#4b6f93" : AppTheme.borderStrong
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
                model: StoryLists.filteredLore(root.pageModel.loreRows,
                    root.loreSearchText, root.worldFilter)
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
                    color: root.selectedLoreId === itemId ? AppTheme.selection
                           : rowMouse.containsMouse ? AppTheme.panelHover : "transparent"
                    border.color: root.selectedLoreId === itemId ? AppTheme.selectionBorder : "transparent"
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
                            DK.Icon {
                                anchors.centerIn: parent
                                name: "globe"
                                color: AppTheme.blue
                                size: 15
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.title
                                color: AppTheme.text; font.pixelSize: 11; font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.subtitle + " · " + root.pageModel.storyEvents("lore", worldRow.itemId).length + " 次已确认变化"
                                color: AppTheme.dim; font.pixelSize: 9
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

    Panel {
        id: loreDetailsCard
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 13
            spacing: 0
            DK.ScrollCollapsibleHeader {
                compactTitle: root.selectedLore.title || "选择设定"
                compactTitleColor: AppTheme.text
                scrollTarget: root.viewIndex === SettingsLorePane.Progression
                    ? progressionPane.scrollFlickable : initialScroll.contentItem
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 13
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            text: qsTr("WORLD / ") + (root.selectedLore.subtitle || "设定").toUpperCase()
                            color: AppTheme.blue; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1
                        }
                        Text {
                            text: root.selectedLore.title || "选择设定"
                            color: AppTheme.text; font.pixelSize: 18; font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("起点资料与已确认变化分开保存；进程按故事位置解析。")
                            color: AppTheme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                        }
                    }
                    CompactButton {
                        text: qsTr("删除");
                        enabled: root.selectedLoreId !== ""
                        onClicked: UiState.requestConfirm("remove-lore", root.selectedLoreId)
                    }
                    ArchiveDelButton{
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 100
                        Layout.alignment: Qt.AlignRight
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#40515a" }
                DK.UnderlineTabBar {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 45
                    Layout.bottomMargin: 10
                    model: [qsTr("初始设定"), qsTr("设定进程")]
                    currentIndex: root.viewIndex
                    onActivated: index => root.viewRequested(index)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                LoreProgressionPane {
                    pageModel: root.pageModel
                    id: progressionPane
                    anchors.fill: parent
                    visible: root.viewIndex === SettingsLorePane.Progression
                    loreId: root.selectedLoreId
                    scrollBarEdgeItem: loreDetailsCard
                    onRelationshipRequested: id => root.relationshipRequested(id)
                }
                DK.ScrollView {
                    id: initialScroll
                    visible: root.viewIndex === SettingsLorePane.Initial
                    anchors.fill: parent
                    scrollBarEdgeItem: loreDetailsCard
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
                                text: qsTr("故事起点　这里保留最初设定；故事中的变化请在章节大纲确认，不覆盖起点。")
                                color: "#bcd3c9"; font.pixelSize: 10; wrapMode: Text.Wrap
                            }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 13
                            FieldSingleLine {
                                Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "设定名称"; value: root.selectedLore.title || ""
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "name", text)
                            }
                            FieldSingleLine {
                                Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "分类 / 类型"; value: root.selectedLore.subtitle || ""
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "category", text)
                            }
                            FieldSingleLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "初始状态"; value: root.selectedLore.initialState || ""
                                placeholder: "故事开始时：开放、封闭、稳定……"
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "initialState", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "核心概述"; value: root.selectedLore.body || ""
                                fieldHeight: 150
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "description", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "规则与适用条件"; value: root.selectedLore.rule || ""
                                placeholder: "什么时候生效？范围、条件和例外是什么？"
                                fieldHeight: 100
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "rule", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true; dense: true
                                label: "限制 / 代价"; value: root.selectedLore.limits || ""
                                fieldHeight: 95
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "limits", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true; dense: true
                                label: "故事表现 / 线索"; value: root.selectedLore.examples || ""
                                fieldHeight: 95
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "examples", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "作者备注"; value: root.selectedLore.authorNotes || ""
                                fieldHeight: 90
                                onEdited: text => root.pageModel.updateLoreField(root.selectedLoreId, "authorNotes", text)
                            }
                        }
                    }
                }
            }
        }
    }
}

