pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "outlinePage"
    enum Tier { Master, Volume, Chapter }
    property int tier: OutlinePage.Chapter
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
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: "WORKFLOW / 03"
                title: "大纲"
                description: "全文定方向，卷承接阶段，章节大纲驱动正文创建与排序。"
            }
            Item {
                Layout.fillWidth: true
            }
        }

        DK.SegmentedControl {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            tabHeight: 36
            minimumTabWidth: 70
            model: [qsTr("全文大纲"), qsTr("卷大纲"), qsTr("章节大纲")]
            currentIndex: root.tier
            onActivated: index => root.tier = index
        }

        OutlineMasterPane {
            visible: root.tier === OutlinePage.Master
        }

        OutlineVolumePane {
            visible: root.tier === OutlinePage.Volume
            selectedVolumeId: root.selectedVolumeId
            selectedVolume: root.selectedVolume
            onSelectedVolumeRequested: id => root.selectedVolumeId = id
            onVolumeUpdated: root.selectedVolume = AppController.volumeById(root.selectedVolumeId)
            onChapterEditRequested: root.tier = OutlinePage.Chapter
        }

        OutlineChapterPane {
            visible: root.tier === OutlinePage.Chapter
            selectedVolumeId: root.selectedVolumeId
            selectedChapter: root.selectedChapter
        }
    }
    Connections {
        target: AppController
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "volume") root.selectedVolumeId = createdId;
            if (kind === "chapter") root.tier = OutlinePage.Chapter;
        }
        function onVolumeRemoved(id: string, replacementId: string): void {
            if (root.selectedVolumeId === id) root.selectedVolumeId = replacementId;
        }
        function onProjectChanged(): void {
            if (!AppController.volumeById(root.selectedVolumeId).id)
                root.selectedVolumeId = AppController.volumeAt(0).id || "";
            root.selectedVolume = AppController.volumeById(root.selectedVolumeId);
        }
    }
}

