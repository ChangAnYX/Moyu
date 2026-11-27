pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "outlinePage"
    property int tier: 2
    property string selectedVolumeId: "v1"
    property var selectedVolume: AppController.volumeById(selectedVolumeId)
    property var selectedChapter: AppController.chapterById(AppController.selectedChapterId)
    onSelectedVolumeIdChanged: {
        selectedVolume = AppController.volumeById(selectedVolumeId);
        AppController.setOutlineContext(tier, selectedVolumeId);
    }
    onTierChanged: AppController.setOutlineContext(tier, selectedVolumeId)
    Component.onCompleted: AppController.setOutlineContext(tier, selectedVolumeId)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.pageMargin
        spacing: Appearance.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Appearance.pageHeaderHeight
            ColumnLayout {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                spacing: Appearance.pageHeaderSpacing
                Text {
                    text: "WORKFLOW / 03"
                    color: Appearance.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "大纲"
                    color: Appearance.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "全文定方向，卷承接阶段，章节大纲驱动正文创建与排序。"
                    color: Appearance.muted
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
            }
            QButton {
                objectName: "undoChapterMove"
                text: "↶ 撤销移动"
                compact: true
                enabled: AppController.canUndoChapterMove
                onClicked: AppController.undoChapterMove()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 39
            radius: Appearance.controlRadius
            color: Appearance.sidebar
            border.color: Appearance.border
            Row {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 3
                Repeater {
                    model: ["全文大纲", "卷大纲", "章节大纲"]
                    delegate: T.Button {
                        id: tierButton
                        required property int index
                        required property string modelData
                        text: modelData
                        implicitHeight: 32
                        implicitWidth: Math.max(70, contentItem.implicitWidth + 20)
                        onClicked: root.tier = tierButton.index
                        contentItem: Text {
                            text: tierButton.text
                            font.pixelSize: 11
                            color: root.tier === tierButton.index ? Appearance.text : Appearance.muted
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: Appearance.controlRadius
                            color: root.tier === tierButton.index ? Appearance.panelHover : "transparent"
                        }
                    }
                }
            }
        }

        OutlineMasterPane {
            visible: root.tier === 0
        }

        OutlineVolumePane {
            visible: root.tier === 1
            selectedVolumeId: root.selectedVolumeId
            selectedVolume: root.selectedVolume
            onSelectedVolumeRequested: id => root.selectedVolumeId = id
            onVolumeUpdated: root.selectedVolume = AppController.volumeById(root.selectedVolumeId)
            onChapterEditRequested: root.tier = 2
        }

        OutlineChapterPane {
            visible: root.tier === 2
            selectedVolumeId: root.selectedVolumeId
            selectedChapter: root.selectedChapter
        }
    }
    Connections {
        target: AppController
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "volume") root.selectedVolumeId = createdId;
            if (kind === "chapter") root.tier = 2;
        }
        function onVolumeRemoved(id: string, replacementId: string): void {
            if (root.selectedVolumeId === id) root.selectedVolumeId = replacementId;
        }
        function onProjectChanged(): void {
            if (!AppController.volumeById(root.selectedVolumeId).id)
                root.selectedVolumeId = AppController.volumeAt(0).id || "";
        }
    }
}
