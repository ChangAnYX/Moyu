import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/StoryLists.js" as StoryLists

Item {
    id: root
    objectName: "settingsCharacterPane"
    property string characterSearchText: ""
    Connections {
        target: UiState
        function onProjectContextChanged() {
            characterSearch.clear()
            root.characterSearchText = ""
        }
    }
    enum View { Initial, Progression }
    readonly property var selectedCharacter: UiState.story.revision >= 0
        ? UiState.story.characterById(UiState.selectedCharacterId) : ({})
    property int viewIndex: SettingsCharacterPane.Initial
    property var progressionRequest: ({ characterId: "", revision: -1 })
    signal viewRequested(int view)
    function refreshProgression(): void {
        if (viewIndex !== SettingsCharacterPane.Progression) return
        const characterId = UiState.selectedCharacterId
        const revision = UiState.story.revision + UiState.timeline.revision
        if (progressionRequest.characterId === characterId && progressionRequest.revision === revision)
            return
        progressionRequest = { characterId: characterId, revision: revision }
    }
    onViewIndexChanged: {
        if (viewIndex === SettingsCharacterPane.Progression) {
            refreshProgression()
            progressionLoader.active = true
        }
    }
    Component.onCompleted: {
        if (viewIndex === SettingsCharacterPane.Progression) {
            refreshProgression()
            progressionLoader.active = true
        }
    }
    signal relationshipRequested(string id)
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property int pendingCount: {
        const revision = UiState.story.revision + UiState.timeline.revision
        let count = 0
        for (let index = 0; index < UiState.writing.chapterCount; ++index)
            count += UiState.timeline.changeProposals(UiState.writing.chapterAt(index).id).length
        return count
    }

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
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {text: qsTr("人物"); color: AppTheme.text;
                        font.pixelSize: 13; font.bold: true }

                    Item { Layout.fillWidth: true }
                    DK.Button {
                        Layout.preferredHeight: 30
                        Layout.alignment: Qt.AlignRight
                        iconName: "add"
                        text: qsTr("新建人物")
                        primary: true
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
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: StoryLists.filteredCharacters(UiState.story.personaRows,
                        root.characterSearchText)
                    delegate: Rectangle {
                        id: characterRow
                        objectName: "characterRow-" + itemId
                        required property string itemId
                        required property string title
                        required property string subtitle
                        required property string accentColor
                        required property var record
                        width: characterList.width
                        height: 48
                        radius: 5
                        color: itemId === UiState.selectedCharacterId ? "#354b4a"
                              : characterMouse.containsMouse ? "#314047" : "transparent"
                        border.color: itemId === UiState.selectedCharacterId ? "#779f9e" : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 6
                            spacing: 8
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: 4
                                color: characterRow.accentColor
                                Text {
                                    anchors.centerIn: parent
                                    text: characterRow.title.substring(0, 1)
                                    color: "white"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: characterRow.title
                                    color: AppTheme.text
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: characterRow.record.role || characterRow.subtitle
                                    color: AppTheme.dim
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea {
                            id: characterMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: UiState.selectedCharacterId = characterRow.itemId
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 9
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    Layout.bottomMargin: 3
                    text: root.pendingCount + " 条变化待确认 · 只在大纲确认后写入进程"
                    color: AppTheme.dim
                    font.pixelSize: 9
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
                spacing: 0
                Panel {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 70
                    color: "#28343b"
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
                            radius: 5
                            color: root.selectedCharacter.color || AppTheme.violet
                            Text {
                                anchors.centerIn: parent
                                text: (root.selectedCharacter.title || " ").substring(0, 1)
                                color: "white"
                                font.pixelSize: 15
                                font.bold: true
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: root.selectedCharacter.title || "人物资料"
                                color: AppTheme.text
                                font.pixelSize: 17
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.viewIndex === SettingsCharacterPane.Progression
                                      ? qsTr("已确认事件与该位置的人物卡并排对应。")
                                      : qsTr("故事起点资料；后续变化不会覆盖这里。")
                                color: AppTheme.muted
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                        DK.SegmentedControl {
                            Layout.alignment: Qt.AlignRight

                            model: [qsTr("初始资料"), qsTr("人物进程")]
                            currentIndex: root.viewIndex
                            onActivated: index => root.viewRequested(index)
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#40505a" }
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Loader {
                        id: progressionLoader
                        anchors.fill: parent
                        anchors.margins: 18
                        visible: root.viewIndex === SettingsCharacterPane.Progression
                        active: false
                        sourceComponent: Component {
                            CharacterProgressionPane {
                                request: root.progressionRequest
                                scrollBarEdgeItem: characterDetailsCard
                                onRelationshipRequested: id => root.relationshipRequested(id)
                            }
                        }
                    }
                    DK.ScrollView {
                        objectName: "characterDetailsScroll"
                        visible: root.viewIndex === SettingsCharacterPane.Initial
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: 16
                        anchors.bottomMargin: 16
                        clip: true
                        contentWidth: availableWidth
                        scrollBarEdgeItem: characterDetailsCard
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 12
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text { text: qsTr("初始人物资料"); color: AppTheme.text; font.pixelSize: 13; font.bold: true }
                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("真实身份与对外身份分开记录；确认的剧情变化将在人物进程中按位置计算。")
                                        color: AppTheme.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                }

                                ColumnLayout {
                                    spacing: 3
                                    CompactButton {
                                        iconName: "chevronRight"
                                        iconOnRight: true
                                        text: qsTr("查看关系图")
                                        enabled: UiState.selectedCharacterId !== ""
                                        onClicked: root.relationshipRequested(UiState.selectedCharacterId)
                                    }
                                }

                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#405058" }
                            Text {
                                Layout.topMargin: 14
                                Layout.bottomMargin: 11
                                text: qsTr("身份")
                                color: "#dcebe7"
                                font.pixelSize: 12
                                font.bold: true
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 16
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "姓名"; value: root.selectedCharacter.title || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "name", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "角色类型"; value: root.selectedCharacter.role || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "role", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "人物标签"; value: root.selectedCharacter.tags || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "tags", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "实际身份"; value: root.selectedCharacter.identity || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "identity", text)
                                }
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#405058" }
                            Text { Layout.topMargin: 14; Layout.bottomMargin: 11; text: qsTr("外貌与行为"); color: "#dcebe7"; font.pixelSize: 12; font.bold: true }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 16
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "容貌"; value: root.selectedCharacter.appearance || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "appearance", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "身材 / 体态"; value: root.selectedCharacter.physique || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "physique", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "性格"; value: root.selectedCharacter.personality || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "personality", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "习惯 / 行为"; value: root.selectedCharacter.habits || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "habits", text)
                                }
                                FieldMultiLine {
                                    Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "语言风格"; value: root.selectedCharacter.speech || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "speech", text)
                                }
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#405058" }
                            Text { Layout.topMargin: 14; Layout.bottomMargin: 11; text: qsTr("经历与能力"); color: "#dcebe7"; font.pixelSize: 12; font.bold: true }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 16
                                columns: 2
                                columnSpacing: 14
                                rowSpacing: 12
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "背景经历"; value: root.selectedCharacter.background || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "background", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "能力 / 特长"; value: root.selectedCharacter.ability || ""
                                    onEdited: UiState.story.updateCharacterField(UiState.selectedCharacterId, "ability", text)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: UiState
        function onSelectedCharacterChanged(): void {
            root.refreshProgression()
        }
    }
    Connections {
        target: UiState.story
        function onRevisionChanged(): void { root.refreshProgression() }
    }
    Connections {
        target: UiState.timeline
        function onRevisionChanged(): void { root.refreshProgression() }
    }
}
