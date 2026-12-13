import QtQuick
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
    property bool creating: false
    property var createDraft: ({ name: "", category: "", initialState: "", description: "",
        rule: "", limits: "", examples: "", authorNotes: "" })
    readonly property var categoryCounts: StoryLists.loreCategoryCounts(root.pageModel.loreRows)
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() {
            root.creating = false
            loreSearch.clear()
            root.loreSearchText = ""
            root.worldFilter = qsTr("全部")
        }
    }
    property int viewIndex: SettingsLorePane.Initial
    signal viewRequested(int view)
    signal relationshipRequested(string id)
    readonly property var selectedLore: root.creating
        ? ({ id: "", title: root.createDraft.name, subtitle: root.createDraft.category,
             initialState: root.createDraft.initialState, body: root.createDraft.description,
             rule: root.createDraft.rule, limits: root.createDraft.limits,
             examples: root.createDraft.examples, authorNotes: root.createDraft.authorNotes })
        : root.pageModel.loreById(selectedLoreId)
    function beginCreate() {
        createDraft = { name: "", category: "", initialState: "", description: "",
            rule: "", limits: "", examples: "", authorNotes: "" }
        creating = true
    }
    function editField(field, value) {
        if (creating) createDraft = Object.assign({}, createDraft, { [field]: value })
        else pageModel.updateLoreField(selectedLoreId, field, value)
    }
    function cancelCreate() { creating = false }
    function submitCreate() {
        const id = pageModel.createLore(createDraft)
        if (id) creating = false
    }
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
            spacing: AppTheme.spacingSm
            RowLayout {
                Text { text: qsTr("世界设定索引"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }
                Item { Layout.fillWidth: true }
                DK.Button {
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignRight
                    iconName: "add"
                    text: qsTr("新建设定")
                    primary: true
                    enabled: !root.creating
                    onClicked: root.beginCreate()
                }
            }

            DK.SearchField {
                id: loreSearch
                Layout.fillWidth: true
                Layout.preferredHeight: 39
                placeholderText: qsTr("搜索设定名称")
                font.pixelSize: AppTheme.fontSizeBodySmall
                onTextChanged: root.loreSearchText = text
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(24, childrenRect.height)
                spacing: 5
                Repeater {
                    model: Object.keys(root.categoryCounts)
                        .filter(category => category === "全部" || root.categoryCounts[category] > 0)
                    delegate: DK.Button {
                        id: filterButton
                        required property string modelData
                        text: modelData + " " + (root.categoryCounts[modelData] || 0)
                        implicitHeight: 24
                        implicitWidth: Math.max(40, contentItem.implicitWidth + 14)
                        onClicked: root.worldFilter = modelData
                        contentItem: Text {
                            text: filterButton.text
                            color: root.worldFilter === filterButton.modelData ? AppTheme.accent : AppTheme.textSecondary
                            font.pixelSize: AppTheme.fontSizeCaption
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: AppTheme.overlayRadius
                            color: root.worldFilter === filterButton.modelData ? AppTheme.accentContainer : AppTheme.surfaceContainerHigh
                            border.color: root.worldFilter === filterButton.modelData ? AppTheme.accent : AppTheme.outline
                        }
                    }
                }
            }
            ListView {
                id: worldList
                interactive: !root.creating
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
                    radius: AppTheme.overlayRadius
                    color: root.selectedLoreId === itemId ? AppTheme.accentContainer
                           : rowMouse.containsMouse ? AppTheme.surfaceContainerHigh : "transparent"
                    border.color: root.selectedLoreId === itemId ? AppTheme.accent : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 9
                        Rectangle {
                            Layout.preferredWidth: 31
                            Layout.preferredHeight: 31
                            radius: AppTheme.overlayRadius
                            color: AppTheme.accentContainer
                            DK.Icon {
                                anchors.centerIn: parent
                                name: "globe"
                                color: AppTheme.accent
                                size: AppTheme.iconSizeSm
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.title
                                color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: worldRow.subtitle + " · " + root.pageModel.storyEvents("lore", worldRow.itemId).length + " 次已确认变化"
                                color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        enabled: !root.creating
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
            spacing: AppTheme.spacingNone
            DK.ScrollCollapsibleHeader {
                compactTitle: root.creating ? qsTr("新建设定") : root.selectedLore.title || "选择设定"
                compactContentColor: AppTheme.textPrimary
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
                            text: root.creating ? qsTr("WORLD / NEW") : qsTr("WORLD / ") + (root.selectedLore.subtitle || "设定").toUpperCase()
                            color: AppTheme.accent; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true; font.letterSpacing: 1
                        }
                        Text {
                            text: root.creating ? qsTr("新建设定") : root.selectedLore.title || "选择设定"
                            color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle2; font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.creating ? qsTr("填写设定内容后点击创建；取消将丢弃本次草稿。")
                                : qsTr("起点资料与已确认变化分开保存；进程按故事位置解析。")
                            color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                        }
                    }
                    CompactButton {
                        visible: !root.creating
                        text: qsTr("删除");
                        enabled: root.selectedLoreId !== ""
                        onClicked: UiState.requestConfirm("remove-lore", root.selectedLoreId)
                    }
                    ArchiveDelButton{
                        visible: !root.creating
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 100
                        Layout.alignment: Qt.AlignRight
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                DK.UnderlineTabBar {
                    visible: !root.creating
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
                    visible: !root.creating && root.viewIndex === SettingsLorePane.Progression
                    loreId: root.selectedLoreId
                    scrollBarEdgeItem: loreDetailsCard
                    onRelationshipRequested: id => root.relationshipRequested(id)
                }
                DK.ScrollView {
                    id: initialScroll
                    visible: root.creating || root.viewIndex === SettingsLorePane.Initial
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
                            color: AppTheme.dataTealContainer
                            Rectangle { width: 2; height: parent.height; color: AppTheme.success }
                            Text {
                                id: baselineNote
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 9
                                text: root.creating ? qsTr("填写设定内容后点击创建；取消将丢弃本次草稿。") : qsTr("故事起点　这里保留最初设定；故事中的变化请在章节大纲确认，不覆盖起点。")
                                color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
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
                                onEdited: text => root.editField("name", text)
                            }
                            FieldSingleLine {
                                Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "分类 / 类型"; value: root.selectedLore.subtitle || ""
                                onEdited: text => root.editField("category", text)
                            }
                            FieldSingleLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 43
                                label: "初始状态"; value: root.selectedLore.initialState || ""
                                placeholder: "故事开始时：开放、封闭、稳定……"
                                onEdited: text => root.editField("initialState", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "核心概述"; value: root.selectedLore.body || ""
                                fieldHeight: 150
                                onEdited: text => root.editField("description", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "规则与适用条件"; value: root.selectedLore.rule || ""
                                placeholder: "什么时候生效？范围、条件和例外是什么？"
                                fieldHeight: 100
                                onEdited: text => root.editField("rule", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true; dense: true
                                label: "限制 / 代价"; value: root.selectedLore.limits || ""
                                fieldHeight: 95
                                onEdited: text => root.editField("limits", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true; dense: true
                                label: "故事表现 / 线索"; value: root.selectedLore.examples || ""
                                fieldHeight: 95
                                onEdited: text => root.editField("examples", text)
                            }
                            FieldMultiLine {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true
                                label: "作者备注"; value: root.selectedLore.authorNotes || ""
                                fieldHeight: 90
                                onEdited: text => root.editField("authorNotes", text)
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: AppTheme.spacingMd
                    visible: root.creating
                    Item { Layout.fillWidth: true }
                    CompactButton { text: qsTr("取消"); onClicked: root.cancelCreate() }
                    CompactButton { text: qsTr("创建"); primary: true; onClicked: root.submitCreate() }
                }
            }
        }
    }
}

