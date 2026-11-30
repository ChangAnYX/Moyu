import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "settingsPage"
    property bool charactersTab: AppController.currentProjectId === "p-demo"
    property bool relationshipTab: false
    property bool characterProgression: false
    property bool loreProgression: false
    property string graphFocusKey: ""
    property string selectedLoreId: "s1"
    property bool loreLoaded: false
    property bool characterLoaded: false
    property bool relationshipLoaded: false
    function showCharacterProgression(id: string): void {
        AppController.selectedCharacterId = id;
        relationshipTab = false;
        charactersTab = true;
        characterProgression = true;
        characterLoaded = true;
    }
    function openRelationshipGraph(type, id) {
        graphFocusKey = type + ":" + id
        relationshipTab = true
    }
    onCharactersTabChanged: {
        if (!relationshipTab) {
            if (charactersTab) characterLoaded = true
            else loreLoaded = true
        }
        AppController.setSettingContext(charactersTab, selectedLoreId)
    }
    onRelationshipTabChanged: {
        if (relationshipTab) relationshipLoaded = true
        else if (charactersTab) characterLoaded = true
        else loreLoaded = true
    }
    onSelectedLoreIdChanged: {
        if (loreLoader.item && loreLoader.item.selectedLoreId !== selectedLoreId)
            loreLoader.item.selectedLoreId = selectedLoreId
        AppController.setSettingContext(charactersTab, selectedLoreId)
    }
    Component.onCompleted: {
        if (charactersTab) characterLoaded = true
        else loreLoaded = true
        AppController.setSettingContext(charactersTab, selectedLoreId)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: DK.Theme.pageMargin

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: DK.Theme.pageHeaderHeight
            spacing: DK.Theme.pageSpacing
            ColumnLayout {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                spacing: DK.Theme.pageHeaderSpacing
                Text {
                    text: "WORKFLOW / 02"
                    color: DK.Theme.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "设定"
                    color: DK.Theme.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "人物与世界保留起点资料；确认事件驱动进程，关系历史在网络中查看。"
                    color: DK.Theme.muted
                    font.pixelSize: 12
                }
            }
            Item { Layout.fillWidth: true }
            DK.Button {
                visible: !root.relationshipTab
                Layout.alignment: Qt.AlignRight | Qt.AlignBottom
                text: root.charactersTab ? "＋ 新建人物卡" : "＋ 新建设定"
                primary: true
                onClicked: AppController.requestForm(root.charactersTab ? "character" : "lore", "")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            spacing: 6
            DK.Button {
                text: "⌘　世界设定   " + AppController.loreCount
                primary: !root.charactersTab && !root.relationshipTab
                onClicked: {
                    root.relationshipTab = false;
                    root.charactersTab = false;
                }
            }
            DK.Button {
                text: "◉　人物卡   " + AppController.characterCount
                primary: root.charactersTab && !root.relationshipTab
                onClicked: { root.relationshipTab = false; root.charactersTab = true }
            }
            DK.Button {
                objectName: "relationshipGraphTab"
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
            color: DK.Theme.border
        }

        Loader {
            id: loreLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.charactersTab && !root.relationshipTab
            active: root.loreLoaded
            sourceComponent: Component {
                SettingsLorePane {
                    selectedLoreId: root.selectedLoreId
                    progression: root.loreProgression
                    onRelationshipRequested: id => root.openRelationshipGraph("lore", id)
                    onSelectedLoreIdChanged: root.selectedLoreId = selectedLoreId
                }
            }
        }

        Loader {
            id: characterLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.charactersTab && !root.relationshipTab
            active: root.characterLoaded
            sourceComponent: Component {
                SettingsCharacterPane {
                    progression: root.characterProgression
                    onRelationshipRequested: id => root.openRelationshipGraph("character", id)
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.relationshipTab
            active: root.relationshipLoaded
            sourceComponent: Component {
                SettingsRelationshipGraph {
                    focusKey: root.graphFocusKey
                    onCharacterRequested: id => {
                        root.relationshipTab = false
                        root.charactersTab = true
                        AppController.selectedCharacterId = id
                    }
                    onLoreRequested: id => {
                        root.relationshipTab = false
                        root.charactersTab = false
                        root.selectedLoreId = id
                    }
                }
            }
        }
    }
    Connections {
        target: AppController
        function onSelectedCharacterChanged(): void {
            if (characterLoader.item)
                characterLoader.item.selectedCharacter = AppController.characterById(AppController.selectedCharacterId);
        }
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "lore") {
                root.charactersTab = false;
                root.relationshipTab = false;
                root.loreProgression = false;
                if (loreLoader.item) loreLoader.item.worldFilter = "全部";
                root.selectedLoreId = createdId;
            } else if (kind === "character") {
                root.charactersTab = true;
                root.relationshipTab = false;
                root.characterProgression = false;
            }
        }
        function onLoreRemoved(id: string): void {
            if (root.selectedLoreId === id)
                root.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
        }
        function onProjectChanged(): void {
            if (!AppController.loreById(root.selectedLoreId).id)
                root.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
            AppController.setSettingContext(root.charactersTab, root.selectedLoreId);
        }
    }
}
