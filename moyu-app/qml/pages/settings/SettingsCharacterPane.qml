import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import QtQuick.Controls as QQC

Item {
    id: root
    objectName: "settingsCharacterPane"
    enum View { Initial, Progression }
    property var selectedCharacter: AppController.characterById(AppController.selectedCharacterId)
    property int viewIndex: SettingsCharacterPane.Initial
    property var progressionRequest: ({ characterId: "", revision: -1 })
    signal viewRequested(int view)
    function refreshProgression(): void {
        if (viewIndex !== SettingsCharacterPane.Progression) return
        const characterId = AppController.selectedCharacterId
        const revision = AppController.storyRevision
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
        const revision = AppController.storyRevision
        let count = 0
        for (let index = 0; index < AppController.chapterCount; ++index)
            count += AppController.changeProposals(AppController.chapterAt(index).id).length
        return count
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 184
            Layout.minimumWidth: 140
            Layout.fillHeight: true
            radius: 7
            color: "#252e35"
            border.color: "#3a424d"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    Layout.bottomMargin: 8
                    Text { Layout.fillWidth: true; text: qsTr("人物"); color: DK.Theme.text; font.pixelSize: 13; font.bold: true }
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: 11
                        color: "#333c47"
                        border.color: "#46515d"
                        Text { anchors.centerIn: parent; text: AppController.characterCount; color: "#cbd6e1"; font.pixelSize: 10 }
                    }
                }
                QQC.TextField {
                    id: characterSearch
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    Layout.bottomMargin: 10
                    placeholderText: qsTr("姓名、身份或标签")
                    color: DK.Theme.text
                    placeholderTextColor: "#ffffff"
                    font.pixelSize: 10
                    onTextChanged: AppController.setCharacterSearch(text)
                    background: Rectangle {
                        radius: 5
                        color: "#1d272e"
                        border.color: characterSearch.activeFocus ? "#93b8bf" : "#475862"
                    }
                }
                ListView {
                    id: characterList
                    objectName: "characterList"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: AppController.filteredCharacters()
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
                        color: itemId === AppController.selectedCharacterId ? "#354b4a"
                              : characterMouse.containsMouse ? "#314047" : "transparent"
                        border.color: itemId === AppController.selectedCharacterId ? "#779f9e" : "transparent"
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
                                    color: DK.Theme.text
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: characterRow.record.role || characterRow.subtitle
                                    color: DK.Theme.dim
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
                            onClicked: AppController.selectedCharacterId = characterRow.itemId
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
                    color: DK.Theme.dim
                    font.pixelSize: 9
                    lineHeight: 1.5
                    wrapMode: Text.Wrap
                }
            }
        }

        Rectangle {
            id: characterDetailsCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 7
            color: "#252d34"
            border.color: "#3a424d"
            clip: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 70
                    color: "#28343b"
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
                                text: (root.selectedCharacter.title || "？").substring(0, 1)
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
                                color: DK.Theme.text
                                font.pixelSize: 17
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.viewIndex === SettingsCharacterPane.Progression
                                      ? qsTr("已确认事件与该位置的人物卡并排对应。")
                                      : qsTr("故事起点资料；后续变化不会覆盖这里。")
                                color: DK.Theme.muted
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
                                    Text { text: qsTr("初始人物资料"); color: DK.Theme.text; font.pixelSize: 13; font.bold: true }
                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("真实身份与对外身份分开记录；确认的剧情变化将在人物进程中按位置计算。")
                                        color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                }

                                ColumnLayout {
                                    spacing: 3
                                    DK.Button {
                                        iconName: "chevronRight"
                                        iconOnRight: true
                                        text: qsTr("查看关系图")
                                        compact: true
                                        enabled: AppController.selectedCharacterId !== ""
                                        onClicked: root.relationshipRequested(AppController.selectedCharacterId)
                                    }
                                }

                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#405058" }
                            Text {
                                Layout.topMargin: 14
                                Layout.bottomMargin: 11
                                text: qsTr("身份与起点状态")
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
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "name", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "角色类型"; value: root.selectedCharacter.role || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "role", text)
                                }
                                FieldSingleLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                                    label: "人物标签"; value: root.selectedCharacter.tags || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "tags", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "实际身份"; value: root.selectedCharacter.identity || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "identity", text)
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
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "appearance", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "身材 / 体态"; value: root.selectedCharacter.physique || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "physique", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "性格"; value: root.selectedCharacter.personality || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "personality", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "习惯 / 行为"; value: root.selectedCharacter.habits || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "habits", text)
                                }
                                FieldMultiLine {
                                    Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "语言风格"; value: root.selectedCharacter.speech || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "speech", text)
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
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "background", text)
                                }
                                FieldMultiLine {
                                    Layout.fillWidth: true; dense: true; fieldHeight: 68
                                    label: "能力 / 特长"; value: root.selectedCharacter.ability || ""
                                    onEdited: AppController.updateCharacterField(AppController.selectedCharacterId, "ability", text)
                                }
                            }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#405058" }
                            Text { Layout.topMargin: 14; text: qsTr("道具与能力目录"); color: DK.Theme.text; font.pixelSize: 13; font.bold: true }
                            Text {
                                Layout.fillWidth: true
                                Layout.topMargin: 3
                                Layout.bottomMargin: 12
                                text: qsTr("只登记需要追踪的资源；后续归属、损毁和解锁由确认事件记录。")
                                color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 15
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: qsTr("重要道具"); color: DK.Theme.text; font.pixelSize: 11; font.bold: true }
                                }
                                Text { text: qsTr("能力解锁"); color: DK.Theme.text; font.pixelSize: 11; font.bold: true }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Repeater {
                                        model: AppController.storyRevision >= 0
                                            ? AppController.importantItems().filter(item => item.initialOwnerId === AppController.selectedCharacterId) : []
                                        delegate: Text {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            text: modelData.name + " · " + (modelData.initialHeld ? "起点持有" : "待获得")
                                            color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                                        }
                                    }
                                    QQC.TextField { id: itemName; Layout.fillWidth: true; placeholderText: qsTr("重要道具名称"); font.pixelSize: 10 }
                                    QQC.TextField { id: itemNote; Layout.fillWidth: true; placeholderText: qsTr("用途 / 说明"); font.pixelSize: 10 }
                                    DK.CheckBox { id: itemHeld; text: qsTr("起点持有"); checked: true }
                                    DK.Button {
                                        text: qsTr("添加道具"); compact: true
                                        onClicked: if (AppController.addImportantItem(AppController.selectedCharacterId, itemName.text, itemNote.text, itemHeld.checked)) {
                                            itemName.clear(); itemNote.clear()
                                        }
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Repeater {
                                        model: root.selectedCharacter.capabilityCatalog || []
                                        delegate: Text {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            text: modelData.name + " · " + (modelData.initialUnlocked ? "起点已解锁" : "起点未解锁")
                                            color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                                        }
                                    }
                                    QQC.TextField { id: capabilityName; Layout.fillWidth: true; placeholderText: qsTr("能力名称"); font.pixelSize: 10 }
                                    QQC.TextField { id: capabilityNote; Layout.fillWidth: true; placeholderText: qsTr("限制 / 用途"); font.pixelSize: 10 }
                                    DK.CheckBox { id: capabilityUnlocked; text: qsTr("起点已解锁") }
                                    DK.Button {
                                        text: qsTr("添加能力"); compact: true
                                        onClicked: if (AppController.addCapability(AppController.selectedCharacterId, capabilityName.text, capabilityNote.text, capabilityUnlocked.checked)) {
                                            capabilityName.clear(); capabilityNote.clear()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: AppController
        function onSelectedCharacterChanged(): void {
            root.refreshProgression()
        }
        function onStoryRevisionChanged(): void {
            root.selectedCharacter = AppController.characterById(AppController.selectedCharacterId)
            root.refreshProgression()
        }
    }
}
