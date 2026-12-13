import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    required property var pageModel
    property Item scrollBarEdgeItem: root
    readonly property var scrollFlickable: progressionScroll.contentItem
    objectName: "loreProgressionPane"
    property string loreId: ""
    signal relationshipRequested(string id)
    property var events: loreId ? root.pageModel.storyEvents("lore", loreId) : []
    property string selectedEventId: ""
    property string timelineAnchor: "latest"
    property string side: "after"
    readonly property var selectedEvent: events.find(event => event.id === selectedEventId) || null
    readonly property var beforePoint: selectedEvent
        ? { chapterId: selectedEvent.chapterId, sceneId: selectedEvent.sceneId || "",
            beatId: selectedEvent.beatId || "", order: selectedEvent.order, side: "before" }
        : { chapterId: timelineAnchor === "start" ? "__start__" : "__latest__" }
    readonly property var afterPoint: selectedEvent
        ? { chapterId: selectedEvent.chapterId, sceneId: selectedEvent.sceneId || "",
            beatId: selectedEvent.beatId || "", order: selectedEvent.order, side: "after" }
        : { chapterId: timelineAnchor === "start" ? "__start__" : "__latest__" }
    readonly property var beforeState: root.pageModel.loreState(loreId, beforePoint)
    readonly property var afterState: root.pageModel.loreState(loreId, afterPoint)
    readonly property var shownPoint: side === "before" ? beforePoint : afterPoint
    readonly property var shownState: side === "before" ? beforeState : afterState
    readonly property var fields: [
        { key: "state", label: "此刻状态" }, { key: "desc", label: "核心概述" },
        { key: "rule", label: "规则与条件" }, { key: "limits", label: "限制 / 代价" }
    ]
    function display(value) { return value === undefined || value === null || value === "" ? qsTr("未设置") : String(value) }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return qsTr("起点")
        return qsTr("第 %1 章").arg(root.pageModel.chapterById(source.chapterId).number || "?")
    }
    onLoreIdChanged: selectedEventId = events.length ? events[events.length - 1].id : ""
    onEventsChanged: if (selectedEventId && !events.some(event => event.id === selectedEventId))
        selectedEventId = events.length ? events[events.length - 1].id : ""

    DK.ScrollView {
        id: progressionScroll
        anchors.fill: parent
        scrollBarEdgeItem: root.scrollBarEdgeItem
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: AppTheme.spacingNone
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 17
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: AppTheme.spacingXs
                    Text { text: qsTr("设定进程"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("只显示已确认变化；没有节点的章节沿用此前状态。")
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                    }
                }
                CompactButton {
                    iconName: "chevronRight"
                    iconOnRight: true
                    text: qsTr("去章节大纲记变化")
                    onClicked: {
                        if (root.selectedEvent)
                            UiState.openEventSource(root.selectedEvent.chapterId, root.selectedEvent.id)
                        else UiState.module = "outline"
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 17
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 340
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.preferredHeight: 28
                        DK.Icon { name: "circleFill"; color: AppTheme.textSecondary; size: AppTheme.iconSizeXs }
                        Text { text: qsTr("故事起点"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                    }
                    Repeater {
                        model: root.events
                        delegate: Rectangle {
                            id: eventCard
                            required property var modelData
                            readonly property bool active: root.selectedEventId === modelData.id
                            Layout.fillWidth: true
                            implicitHeight: eventTexts.implicitHeight + 18
                            color: active ? AppTheme.successContainer : AppTheme.surfaceContainer
                            border.color: active ? AppTheme.textSecondary : AppTheme.outlineVariant
                            ColumnLayout {
                                id: eventTexts
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 9
                                spacing: 3
                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("第 %1 章 · %2").arg(eventCard.modelData.chapterNumber).arg(eventCard.modelData.title)
                                    color: AppTheme.dataTeal; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: eventCard.modelData.title
                                    color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true; wrapMode: Text.Wrap
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: eventCard.modelData.note || qsTr("已确认的剧情事实")
                                    color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedEventId = eventCard.modelData.id
                            }
                        }
                    }
                    Text {
                        visible: root.events.length === 0
                        Layout.fillWidth: true
                        text: qsTr("尚无已确认变化。提到这条设定不等于它发生了变化。")
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 550
                    implicitHeight: resolvedContent.implicitHeight + 15
                    color: "transparent"
                    Rectangle { width: 1; height: parent.height; color: AppTheme.outlineVariant }
                    ColumnLayout {
                        id: resolvedContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 17
                        spacing: AppTheme.spacingNone
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 10
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Text { text: qsTr("该位置的设定结果"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeMicro }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.selectedEvent
                                          ? qsTr("第 %1 章 · %2").arg(root.selectedEvent.chapterNumber)
                                              .arg(root.side === "before" ? qsTr("事件前") : qsTr("事件后"))
                                          : root.timelineAnchor === "start" ? qsTr("故事起点") : qsTr("最新位置")
                                    color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true; wrapMode: Text.Wrap
                                }
                            }
                            DK.SegmentedControl {
                                visible: !!root.selectedEvent
                                tabHeight: 25
                                inset: 2
                                model: [qsTr("事件前"), qsTr("事件后")]
                                currentIndex: root.side === "before" ? 0 : 1
                                backgroundColor: AppTheme.surfaceContainerLow
                                selectedBackgroundColor: AppTheme.accentContainer
                                selectedContentColor: AppTheme.accent
                                contentColor: AppTheme.textSecondary
                                onActivated: index => root.side = index === 0 ? "before" : "after"
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                        Text {
                            visible: !!root.selectedEvent
                            Layout.fillWidth: true
                            Layout.topMargin: 9
                            Layout.bottomMargin: 3
                            text: root.selectedEvent ? root.selectedEvent.note || qsTr("已确认的剧情事实") : ""
                            color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                        }
                        Repeater {
                            model: root.fields
                            delegate: ColumnLayout {
                                id: loreField
                                required property var modelData
                                readonly property var fieldSource: root.shownState.sources
                                    ? root.shownState.sources[modelData.key] : null
                                readonly property bool hasSource: !!(fieldSource && fieldSource.chapterId && fieldSource.id)
                                Layout.fillWidth: true
                                Layout.topMargin: 10
                                Layout.bottomMargin: 10
                                spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption
                                    }
                                    Text {
                                        visible: !loreField.hasSource
                                        text: qsTr("起点")
                                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro
                                    }
                                    SourceLinkButton {
                                        visible: loreField.hasSource
                                        text: root.sourceLabel(loreField.fieldSource)
                                        onClicked: UiState.openEventSource(loreField.fieldSource.chapterId,
                                                                               loreField.fieldSource.id)
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.display(root.shownState[modelData.key])
                                    color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
                                }
                                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                            }
                        }
                        CompactButton {
                            visible: !!root.selectedEvent
                            Layout.topMargin: AppTheme.spacingMd
                            iconName: "chevronRight"; iconOnRight: true; text: qsTr("查看本章变化记录");
                            onClicked: UiState.openEventSource(root.selectedEvent.chapterId, root.selectedEvent.id)
                        }
                    }
                }
            }
        }
    }
}
