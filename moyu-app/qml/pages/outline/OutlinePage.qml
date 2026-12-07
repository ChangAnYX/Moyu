pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "outlinePage"
    enum Tier { Master, Volume, Chapter }
    property int tier: OutlinePage.Chapter
    property string selectedVolumeId: ""
    readonly property var selectedVolume: UiState.writing.volumeById(selectedVolumeId)
    property var selectedChapter: UiState.writing.chapterById(UiState.selectedChapterId)
    function revealEvent(chapterId, eventId) {
        const chapter = UiState.writing.chapterById(chapterId)
        if (!chapter.id) return false
        selectedVolumeId = chapter.volume_id
        tier = OutlinePage.Chapter
        UiState.selectedChapterId = chapterId
        chapterPane.revealEvent(eventId)
        return true
    }
    onSelectedVolumeIdChanged: {
        UiState.setOutlineContext(tier, selectedVolumeId);
    }
    onTierChanged: UiState.setOutlineContext(tier, selectedVolumeId)
    Component.onCompleted: {
        selectedVolumeId = UiState.writing.volumeRows[0]?.id || ""
        UiState.setOutlineContext(tier, selectedVolumeId)
    }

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
            onChapterEditRequested: root.tier = OutlinePage.Chapter
        }

        OutlineChapterPane {
            id: chapterPane
            visible: root.tier === OutlinePage.Chapter
            selectedVolumeId: root.selectedVolumeId
            selectedChapter: root.selectedChapter
        }
    }
    Connections {
        target: UiState
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "volume") root.selectedVolumeId = createdId;
            if (kind === "chapter") root.tier = OutlinePage.Chapter;
        }
        function onVolumeRemoved(id: string, replacementId: string): void {
            if (root.selectedVolumeId === id) root.selectedVolumeId = replacementId;
        }
        function onProjectContextChanged(): void {
            if (!UiState.writing.volumeById(root.selectedVolumeId).id)
                root.selectedVolumeId = UiState.writing.volumeAt(0).id || "";
            UiState.setOutlineContext(root.tier, root.selectedVolumeId)
        }
    }
}

