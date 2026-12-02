import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "settingsPage"
    property int currentTab: AppController.currentProjectId === "p-demo"
                             ? AppController.SettingCharacters : AppController.SettingLore
    property int characterView: SettingsCharacterPane.Initial
    property int loreView: SettingsLorePane.Initial
    property string graphFocusKey: ""
    property string selectedLoreId: "s1"
    function loaderForTab(tab: int): Loader {
        switch (tab) {
        case AppController.SettingCharacters: return characterLoader;
        case AppController.SettingRelationships: return relationshipLoader;
        default: return loreLoader;
        }
    }
    function showCharacterProgression(id: string): void {
        AppController.selectedCharacterId = id;
        characterView = SettingsCharacterPane.Progression;
        currentTab = AppController.SettingCharacters;
    }
    function openRelationshipGraph(type, id) {
        graphFocusKey = type + ":" + id
        currentTab = AppController.SettingRelationships
    }
    onCurrentTabChanged: {
        loaderForTab(currentTab).active = true;
        AppController.setSettingContext(currentTab, selectedLoreId);
    }
    onSelectedLoreIdChanged: {
        if (loreLoader.item && loreLoader.item.selectedLoreId !== selectedLoreId)
            loreLoader.item.selectedLoreId = selectedLoreId
        AppController.setSettingContext(currentTab, selectedLoreId)
    }
    Component.onCompleted: {
        loaderForTab(currentTab).active = true;
        AppController.setSettingContext(currentTab, selectedLoreId)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            spacing: AppTheme.pageSpacing
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: qsTr("WORKFLOW / 02")
                title: qsTr("设定")
                description: qsTr("人物与世界保留起点资料；确认事件驱动进程，关系历史在网络中查看。")
            }
            Item { Layout.fillWidth: true }
            DK.Button {
                visible: root.currentTab !== AppController.SettingRelationships
                Layout.alignment: Qt.AlignRight | Qt.AlignBottom
                iconName: "add"
                text: root.currentTab === AppController.SettingCharacters ? qsTr("新建人物卡") : qsTr("新建设定")
                primary: true
                onClicked: AppController.requestForm(root.currentTab === AppController.SettingCharacters ? "character" : "lore", "")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            spacing: 6
            DK.Button {
                iconName: "globe"
                text: qsTr("世界设定 %1").arg(AppController.loreCount)
                primary: root.currentTab === AppController.SettingLore
                onClicked: root.currentTab = AppController.SettingLore
            }
            DK.Button {
                iconName: "contact"
                text: qsTr("人物卡 %1").arg(AppController.characterCount)
                primary: root.currentTab === AppController.SettingCharacters
                onClicked: root.currentTab = AppController.SettingCharacters
            }
            DK.Button {
                objectName: "relationshipGraphTab"
                iconName: "iOT"
                text: qsTr("关系图 %1").arg(AppController.storyRevision >= 0 ? AppController.relationTypes().length : 0)
                primary: root.currentTab === AppController.SettingRelationships
                onClicked: root.currentTab = AppController.SettingRelationships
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
            visible: root.currentTab === AppController.SettingLore
            active: false
            sourceComponent: Component {
                SettingsLorePane {
                    selectedLoreId: root.selectedLoreId
                    viewIndex: root.loreView
                    onViewRequested: view => root.loreView = view
                    onRelationshipRequested: id => root.openRelationshipGraph("lore", id)
                    onSelectedLoreIdChanged: root.selectedLoreId = selectedLoreId
                }
            }
        }

        Loader {
            id: characterLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.currentTab === AppController.SettingCharacters
            active: false
            sourceComponent: Component {
                SettingsCharacterPane {
                    viewIndex: root.characterView
                    onViewRequested: view => root.characterView = view
                    onRelationshipRequested: id => root.openRelationshipGraph("character", id)
                }
            }
        }

        Loader {
            id: relationshipLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.currentTab === AppController.SettingRelationships
            active: false
            sourceComponent: Component {
                SettingsRelationshipGraph {
                    focusKey: root.graphFocusKey
                    onCharacterRequested: id => {
                        root.currentTab = AppController.SettingCharacters
                        AppController.selectedCharacterId = id
                    }
                    onLoreRequested: id => {
                        root.currentTab = AppController.SettingLore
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
                root.currentTab = AppController.SettingLore;
                root.loreView = SettingsLorePane.Initial;
                if (loreLoader.item) loreLoader.item.worldFilter = "全部";
                root.selectedLoreId = createdId;
            } else if (kind === "character") {
                root.currentTab = AppController.SettingCharacters;
                root.characterView = SettingsCharacterPane.Initial;
            }
        }
        function onLoreRemoved(id: string): void {
            if (root.selectedLoreId === id)
                root.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
        }
        function onProjectChanged(): void {
            if (!AppController.loreById(root.selectedLoreId).id)
                root.selectedLoreId = AppController.loreCount ? AppController.loreAt(0).id : "";
            AppController.setSettingContext(root.currentTab, root.selectedLoreId);
        }
    }
}
