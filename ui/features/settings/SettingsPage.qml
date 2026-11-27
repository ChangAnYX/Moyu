import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "settingsPage"
    property bool charactersTab: AppController.currentProjectId === "p-demo"
    property bool relationshipTab: false
    property bool characterProgression: false
    property bool loreProgression: false
    property string graphFocusKey: ""
    function openRelationshipGraph(type, id) {
        graphFocusKey = type + ":" + id
        relationshipTab = true
    }
    onCharactersTabChanged: AppController.setSettingContext(charactersTab, loreWorkspace.selectedLoreId)
    Component.onCompleted: AppController.setSettingContext(charactersTab, loreWorkspace.selectedLoreId)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.pageMargin
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 86
            Layout.bottomMargin: 9
            ColumnLayout {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                spacing: Appearance.pageHeaderSpacing
                Text {
                    text: "WORKFLOW / 02"
                    color: Appearance.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "设定"
                    color: Appearance.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "人物与世界保留起点资料；确认事件驱动进程，关系历史在网络中查看。"
                    color: Appearance.muted
                    font.pixelSize: 12
                }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 8
                QButton {
                    visible: !root.relationshipTab
                    Layout.alignment: Qt.AlignRight
                    text: root.charactersTab ? "＋ 新建人物卡" : "＋ 新建设定"
                    primary: true
                    onClicked: AppController.requestForm(root.charactersTab ? "character" : "lore", "")
                }
                Rectangle {
                    visible: root.charactersTab && !root.relationshipTab
                    Layout.alignment: Qt.AlignRight
                    Layout.preferredWidth: 143
                    Layout.preferredHeight: 34
                    radius: 6
                    color: "#202a31"
                    border.color: "#52636b"
                    Row {
                        anchors.centerIn: parent
                        spacing: 2
                        Repeater {
                            model: ["初始资料", "人物进程"]
                            delegate: T.Button {
                                required property int index
                                required property string modelData
                                text: modelData
                                width: index === 0 ? 66 : 69
                                height: 27
                                onClicked: root.characterProgression = index === 1
                                contentItem: Text {
                                    text: parent.text
                                    color: (root.characterProgression === (index === 1)) ? "#f0faf5" : "#aebec7"
                                    font.pixelSize: 10
                                    font.bold: root.characterProgression === (index === 1)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    radius: 4
                                    color: root.characterProgression === (index === 1) ? "#45615f" : "transparent"
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 49
            spacing: 7
            QButton {
                Layout.preferredHeight: 43
                text: "⌘　世界设定   " + AppController.loreCount
                primary: !root.charactersTab && !root.relationshipTab
                onClicked: {
                    root.relationshipTab = false;
                    root.charactersTab = false;
                }
            }
            QButton {
                Layout.preferredHeight: 43
                text: "◉　人物卡   " + AppController.characterCount
                primary: root.charactersTab && !root.relationshipTab
                onClicked: { root.relationshipTab = false; root.charactersTab = true }
            }
            QButton {
                objectName: "relationshipGraphTab"
                Layout.preferredHeight: 43
                text: "◎　关系图   " + (AppController.storyRevision >= 0 ? AppController.relationTypes().length : 0)
                primary: root.relationshipTab
                onClicked: root.relationshipTab = true
            }
            Item {
                Layout.fillWidth: true
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.bottomMargin: 12
            color: Appearance.border
        }

        SettingsLorePane {
            id: loreWorkspace
            visible: !root.charactersTab && !root.relationshipTab
            progression: root.loreProgression
            onRelationshipRequested: id => root.openRelationshipGraph("lore", id)
            onSelectedLoreIdChanged: AppController.setSettingContext(root.charactersTab, selectedLoreId)
        }

        SettingsCharacterPane {
            id: characterWorkspace
            visible: root.charactersTab && !root.relationshipTab
            progression: root.characterProgression
            onRelationshipRequested: id => root.openRelationshipGraph("character", id)
        }

        SettingsRelationshipGraph {
            visible: root.relationshipTab
            focusKey: root.graphFocusKey
            onCharacterRequested: id => {
                root.relationshipTab = false
                root.charactersTab = true
                AppController.selectedCharacterId = id
            }
            onLoreRequested: id => {
                root.relationshipTab = false
                root.charactersTab = false
                loreWorkspace.selectedLoreId = id
            }
        }
    }
    Connections {
        target: AppController
        function onSelectedCharacterChanged(): void {
            characterWorkspace.selectedCharacter = AppController.characterById(AppController.selectedCharacterId);
        }
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "lore") {
                root.charactersTab = false;
                root.relationshipTab = false;
                root.loreProgression = false;
                loreWorkspace.worldFilter = "全部";
                loreWorkspace.selectedLoreId = createdId;
            } else if (kind === "character") {
                root.charactersTab = true;
                root.relationshipTab = false;
                root.characterProgression = false;
            }
        }
        function onLoreRemoved(id: string): void {
            if (loreWorkspace.selectedLoreId === id)
                loreWorkspace.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
        }
        function onProjectChanged(): void {
            if (!AppController.loreById(loreWorkspace.selectedLoreId).id)
                loreWorkspace.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
            AppController.setSettingContext(root.charactersTab, loreWorkspace.selectedLoreId);
        }
    }
}
