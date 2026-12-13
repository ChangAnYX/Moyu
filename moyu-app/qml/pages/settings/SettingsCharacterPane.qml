import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/StoryLists.js" as StoryLists

Item {
    id: root
    required property var pageModel
    objectName: "settingsCharacterPane"
    property string characterSearchText: ""
    property bool creating: false
    property var createDraft: ({ name: "", role: "", tags: "", identity: "", appearance: "",
        physique: "", personality: "", habits: "", speech: "", background: "", ability: "" })
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() {
            root.creating = false
            characterSearch.clear()
            root.characterSearchText = ""
        }
    }
    enum View { Initial, Progression }
    readonly property var selectedCharacter: root.creating
        ? ({ id: "", title: root.createDraft.name, role: root.createDraft.role,
             tags: root.createDraft.tags, identity: root.createDraft.identity,
             appearance: root.createDraft.appearance, physique: root.createDraft.physique,
             personality: root.createDraft.personality, habits: root.createDraft.habits,
             speech: root.createDraft.speech, background: root.createDraft.background,
             ability: root.createDraft.ability, color: AppTheme.secondaryAccent })
        : root.pageModel.characterById(UiState.selectedCharacterId)
    function beginCreate() {
        createDraft = { name: "", role: "", tags: "", identity: "", appearance: "",
            physique: "", personality: "", habits: "", speech: "", background: "", ability: "" }
        viewRequested(SettingsCharacterPane.Initial)
        creating = true
    }
    function editField(field, value) {
        if (creating) createDraft = Object.assign({}, createDraft, { [field]: value })
        else pageModel.updateCharacterField(UiState.selectedCharacterId, field, value)
    }
    function cancelCreate() { creating = false }
    function submitCreate() {
        const id = pageModel.createCharacter(createDraft)
        if (id) creating = false
    }
    function textToColor(text) {
      const value = text === undefined || text === null ? "" : String(text)
      let hash = 2166136261;
      for (let i = 0; i < value.length; i++) {
        hash ^= value.charCodeAt(i);
        hash = Math.imul(hash, 16777619);
      }
      hash >>>= 0;
      const r = 50 + (hash & 0xFF) % 171;
      const g = 50 + ((hash >>> 8) & 0xFF) % 171;
      const b = 50 + ((hash >>> 16) & 0xFF) % 171;
      return `#${[r, g, b]
        .map(v => v.toString(16).padStart(2, "0"))
        .join("")}`;
    }

    property int viewIndex: SettingsCharacterPane.Initial
    readonly property var progressionRequest: ({ characterId: UiState.selectedCharacterId,
        people: root.pageModel.personaRows, events: root.pageModel.eventRows,
        relations: root.pageModel.relationRows })
    signal viewRequested(int view)
    onViewIndexChanged: {
        if (viewIndex === SettingsCharacterPane.Progression) {
            progressionLoader.active = true
        }
    }
    Component.onCompleted: {
        if (viewIndex === SettingsCharacterPane.Progression) {
            progressionLoader.active = true
        }
    }
    signal relationshipRequested(string id)
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property int pendingCount: root.pageModel.proposalRows.length

    RowLayout {
        anchors.fill: parent
        spacing: 11

        Panel {
            Layout.preferredWidth: Math.max(150, root.width * 0.20)
            Layout.minimumWidth: 150
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: AppTheme.spacingSm

                RowLayout {
                    Layout.fillWidth: true
                    Text {text: qsTr("人物"); color: AppTheme.textPrimary;
                        font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }

                    Item { Layout.fillWidth: true }
                    DK.Button {
                        Layout.preferredHeight: 30
                        Layout.alignment: Qt.AlignRight
                        iconName: "add"
                        text: qsTr("新建人物")
                        primary: true
                        enabled: !root.creating
                        onClicked: root.beginCreate()
                    }
                }

                DK.SearchField {
                    id: characterSearch
                    Layout.fillWidth: true
                    Layout.preferredHeight: 39
                    placeholderText: qsTr("搜索姓名、身份或标签")
                    onTextChanged: root.characterSearchText = text
                }
                ListView {
                    id: characterList
                    objectName: "characterList"
                    interactive: !root.creating
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: AppTheme.spacingXs
                    model: StoryLists.filteredCharacters(root.pageModel.personaRows,
                        root.characterSearchText)
                    delegate: Rectangle {
                        id: characterRow
                        objectName: "characterRow-" + itemId
                        required property string itemId
                        required property string title
                        required property string subtitle
                        required property var record
                        width: characterList.width
                        height: 48
                        radius: AppTheme.controlRadius
                        color: itemId === UiState.selectedCharacterId ? AppTheme.dataTealContainer
                              : characterMouse.containsMouse ? AppTheme.surfaceContainer : "transparent"
                        border.color: itemId === UiState.selectedCharacterId ? AppTheme.dataTeal : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 6
                            spacing: AppTheme.spacingSm
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: AppTheme.radiusSm
                                color: textToColor(characterRow.title)
                                Text {
                                    anchors.centerIn: parent
                                    text: characterRow.title.substring(0, 1)
                                    color: AppTheme.textOnColor
                                    font.pixelSize: AppTheme.fontSizeBodySmall
                                    font.bold: true
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: characterRow.title
                                    color: AppTheme.textPrimary
                                    font.pixelSize: AppTheme.fontSizeBodySmall
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: characterRow.record.role || characterRow.subtitle
                                    color: AppTheme.textTertiary
                                    font.pixelSize: AppTheme.fontSizeMicro
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea {
                            id: characterMouse
                            anchors.fill: parent
                            enabled: !root.creating
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: UiState.selectedCharacterId = characterRow.itemId
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 9
                    Layout.leftMargin: AppTheme.spacingXs
                    Layout.rightMargin: AppTheme.spacingXs
                    Layout.bottomMargin: 3
                    text: root.pendingCount + " 条变化待确认 · 只在大纲确认后写入进程"
                    color: AppTheme.textTertiary
                    font.pixelSize: AppTheme.fontSizeMicro
                    lineHeight: 1.5
                    wrapMode: Text.Wrap
                }
            }
        }

        Panel {
            id: characterDetailsCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ColumnLayout {
                anchors.fill: parent
                spacing: AppTheme.spacingNone
                Panel {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 70
                    color: AppTheme.surfaceContainer
                    bottomLeftRadius: 0
                    bottomRightRadius: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 17
                        anchors.rightMargin: 17
                        spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 39
                            Layout.preferredHeight: 39
                            radius: AppTheme.controlRadius
                            color: textToColor(root.selectedCharacter.title)
                            Text {
                                anchors.centerIn: parent
                                text: (root.selectedCharacter.title || " ").substring(0, 1)
                                color: AppTheme.textOnColor
                                font.pixelSize: AppTheme.scaledFont(15)
                                font.bold: true
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: root.creating ? qsTr("新建人物") : root.selectedCharacter.title || "人物资料"
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.scaledFont(17)
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.creating ? qsTr("填写人物资料后点击创建；取消将丢弃本次草稿。")
                                      : root.viewIndex === SettingsCharacterPane.Progression
                                      ? qsTr("已确认事件与该位置的人物卡并排对应。")
                                      : qsTr("故事起点资料；后续变化不会覆盖这里。")
                                color: AppTheme.textSecondary
                                font.pixelSize: AppTheme.fontSizeCaption
                                elide: Text.ElideRight
                            }
                        }
                        DK.SegmentedControl {
                            Layout.alignment: Qt.AlignRight
                            visible: !root.creating

                            model: [qsTr("初始资料"), qsTr("人物进程")]
                            currentIndex: root.viewIndex
                            onActivated: index => root.viewRequested(index)
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Loader {
                        id: progressionLoader
                        anchors.fill: parent
                        anchors.margins: 18
                        visible: !root.creating && root.viewIndex === SettingsCharacterPane.Progression
                        active: false
                        sourceComponent: Component {
                            CharacterProgressionPane {
                                pageModel: root.pageModel
                                request: root.progressionRequest
                                scrollBarEdgeItem: characterDetailsCard
                                onRelationshipRequested: id => root.relationshipRequested(id)
                            }
                        }
                    }
                    DK.ScrollView {
                        objectName: "characterDetailsScroll"
                        visible: root.creating || root.viewIndex === SettingsCharacterPane.Initial
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: AppTheme.spacingMd
                        anchors.bottomMargin: root.creating ? 76 : AppTheme.spacingMd
                        clip: true
                        contentWidth: availableWidth
                        scrollBarEdgeItem: characterDetailsCard
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: AppTheme.spacingNone
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: AppTheme.spacingMd
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text { text: root.creating ? qsTr("新建人物卡") : qsTr("初始人物资料"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }
                                    Text {
                                        Layout.fillWidth: true
                                        text: root.creating ? qsTr("创建前可填写完整起点资料；空白字段可以稍后补充。") : qsTr("真实身份与对外身份分开记录；确认的剧情变化将在人物进程中按位置计算。")
                                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                }

                                ColumnLayout {
                                    spacing: 3
                                    CompactButton {
                                        iconName: "chevronRight"
                                        iconOnRight: true
                                        text: qsTr("查看关系图")
                                        visible: !root.creating
                                        enabled: UiState.selectedCharacterId !== ""
                                        onClicked: root.relationshipRequested(UiState.selectedCharacterId)
                                    }
                                }

                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                            Text {
                                Layout.topMargin: 14
                                Layout.bottomMargin: 11
                                text: qsTr("身份")
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeBody
                                font.bold: true
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: AppTheme.spacingMd
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "姓名"; value: root.selectedCharacter.title || ""
                                    onEdited: text => root.editField("name", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "角色类型"; value: root.selectedCharacter.role || ""
                                    onEdited: text => root.editField("role", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "人物标签"; value: root.selectedCharacter.tags || ""
                                    onEdited: text => root.editField("tags", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "实际身份"; value: root.selectedCharacter.identity || ""
                                    onEdited: text => root.editField("identity", text)
                                }
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                            Text { Layout.topMargin: 14; Layout.bottomMargin: 11; text: qsTr("外貌与行为"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: AppTheme.spacingMd
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "容貌"; value: root.selectedCharacter.appearance || ""
                                    onEdited: text => root.editField("appearance", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "身材 / 体态"; value: root.selectedCharacter.physique || ""
                                    onEdited: text => root.editField("physique", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "性格"; value: root.selectedCharacter.personality || ""
                                    onEdited: text => root.editField("personality", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "习惯 / 行为"; value: root.selectedCharacter.habits || ""
                                    onEdited: text => root.editField("habits", text)
                                }
                                FieldMultiLine {
                                    Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "语言风格"; value: root.selectedCharacter.speech || ""
                                    onEdited: text => root.editField("speech", text)
                                }
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                            Text { Layout.topMargin: 14; Layout.bottomMargin: 11; text: qsTr("经历与能力"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: AppTheme.spacingMd
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "背景经历"; value: root.selectedCharacter.background || ""
                                    onEdited: text => root.editField("background", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "能力 / 特长"; value: root.selectedCharacter.ability || ""
                                    onEdited: text => root.editField("ability", text)
                                }
                            }
                        }
                    }
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: AppTheme.spacingMd
                        visible: root.creating
                        Item { Layout.fillWidth: true }
                        CompactButton { text: qsTr("取消"); onClicked: root.cancelCreate() }
                        CompactButton { text: qsTr("创建"); primary: true; onClicked: root.submitCreate() }
                    }
                }
            }
        }
    }
}
