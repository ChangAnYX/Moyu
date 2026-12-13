import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    required property var pageModel
    enum DetailState { DetailsExpanded, DetailsCollapsed }
    objectName: "characterProgressionPane"
    property Item scrollBarEdgeItem: root
    property var request: ({ characterId: "" })
    readonly property string characterId: request.characterId || ""
    signal relationshipRequested(string id)
    readonly property var progressionData: request.characterId
        ? root.pageModel.characterProgression(request.characterId)
        : ({ events: [], startState: ({}), latestState: ({}) })
    readonly property var events: progressionData.events || []
    property string selectedEventId: ""
    property string side: "after"
    property int detailState: CharacterProgressionPane.DetailsExpanded
    readonly property var selectedEvent: events.find(event => event.id === selectedEventId) || null
    readonly property var shownPoint: selectedEvent ? eventPoint(selectedEvent, side) : { chapterId: "__latest__" }
    readonly property var shownState: selectedEvent
        ? (side === "before" ? selectedEvent.beforeState : selectedEvent.afterState)
        : (progressionData.latestState || ({}))
    readonly property var beforeState: selectedEvent ? selectedEvent.beforeState : (progressionData.latestState || ({}))
    readonly property var afterState: selectedEvent ? selectedEvent.afterState : (progressionData.latestState || ({}))
    readonly property var fields: [
        { key: "appearance", label: "外貌" }, { key: "physique", label: "身材 / 体态" },
        { key: "personality", label: "性格" }, { key: "speech", label: "说话方式" },
        { key: "identity", label: "身份信息" }, { key: "habits", label: "行为习惯" },
        { key: "background", label: "背景经历" }, { key: "ability", label: "能力 / 特长" }
    ]

    function eventPoint(event, eventSide) {
        return { chapterId: event.chapterId, sceneId: event.sceneId || "",
                 beatId: event.beatId || "", order: event.order, side: eventSide }
    }
    function locateLastEvent() {
        if (events.length === 0) return
        selectedEventId = events[events.length - 1].id
        Qt.callLater(scrollToSelectedEvent)
    }
    function scrollToSelectedEvent() {
        const index = events.findIndex(event => event.id === selectedEventId)
        if (index < 0) return
        eventList.positionViewAtIndex(index, ListView.Beginning)
    }
    function display(value) {
        if (value === undefined || value === null || value === "") return "尚未填写"
        if (value === true) return "是"
        if (value === false) return "否"
        if (value === "deceased") return "已故"
        if (value === "alive") return "存活"
        if (value === "unaware") return "尚未知情"
        if (value === "suspect") return "开始怀疑"
        if (value === "knows") return "已知真相"
        return String(value)
    }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return "起点"
        const chapter = root.pageModel.chapterById(source.chapterId)
        return "第 " + (chapter.number || "?") + " 章"
    }
    function effectLabels(event) {
        const result = []
        for (const effect of event.effects || []) {
            if (effect.type === "character" && effect.charId === characterId)
                result.push(...(effect.field ? [effect.field] : Object.keys(effect.fields || {})).map(key => ({
                    stage: "剧情阶段", state: "此刻状态", displayName: "对外名字",
                    identity: "身份信息", appearance: "外貌", ability: "能力"
                })[key] || key))
            else if (effect.type === "relation") result.push("关系变化")
            else if (effect.type === "item") result.push("重要道具")
            else if (effect.type === "death") result.push("生命状态")
        }
        return [...new Set(result)]
    }
    function impactRows(event) {
        const labels = [
            { key: "stage", label: "剧情阶段" }, { key: "state", label: "此刻状态" },
            { key: "displayName", label: "对外名字" }, { key: "identity", label: "身份信息" },
            { key: "appearance", label: "外貌" }, { key: "ability", label: "能力" },
            { key: "lifeStatus", label: "生命状态" }, { key: "readerKnowledge", label: "读者认知" }
        ]
        return labels.filter(field => String(event.beforeState[field.key] || "")
                                     !== String(event.afterState[field.key] || ""))
                     .map(field => ({ label: field.label,
                                      before: display(event.beforeState[field.key]),
                                      after: display(event.afterState[field.key]) }))
    }
    function eventTone(event) {
        const types = (event.effects || []).map(effect => effect.type)
        if (types.includes("death")) return AppTheme.errorColor
        if (types.includes("capability")) return AppTheme.success
        if (types.includes("item")) return AppTheme.warning
        if (types.includes("relation")) return AppTheme.secondaryAccent
        return AppTheme.accent
    }
    function extraText(key, state, point) {
        if (key === "items") return (state.items || []).map(item => item.name).join("、") || "无"
        if (key === "abilities") return (state.capabilityCatalog || [])
            .filter(item => state.abilityStates && state.abilityStates[item.id])
            .map(item => item.name).join("、") || "无"
        if (key === "knowledge") return Object.keys(state.knowledgeByChar || {})
            .map(id => (root.pageModel.characterState(id, point).displayName || id) + "：" + display(state.knowledgeByChar[id]))
            .join("；") || "无"
        return root.pageModel.relationTypes()
            .filter(item => (item.fromType === "character" && item.from === characterId)
                         || (item.toType === "character" && item.to === characterId))
            .map(item => {
                const relation = root.pageModel.relationState(item.id, point)
                return relation.active ? item.label + "（" + relation.state + "）" : ""
            })
            .filter(text => text !== "")
            .join("；") || "无"
    }
    onCharacterIdChanged: selectedEventId = events.length ? events[events.length - 1].id : ""
    onEventsChanged: {
        if (selectedEventId && !events.some(event => event.id === selectedEventId))
            selectedEventId = events.length ? events[events.length - 1].id : ""
    }

    DK.ScrollView {
        id: progressionScroll
        objectName: "characterProgressionScroll"
        anchors.fill: parent
        scrollBarEdgeItem: root.scrollBarEdgeItem
        clip: true
        contentWidth: availableWidth
        ListView {
            id: eventList
            objectName: "characterProgressionEventList"
            anchors.fill: parent
            clip: true
            model: root.events.length
            reuseItems: true
            cacheBuffer: Math.max(0, height / 2)
            spacing: AppTheme.spacingNone
            header: ColumnLayout {
                width: eventList.width
                height: implicitHeight
                spacing: AppTheme.spacingNone
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 14
                spacing: AppTheme.spacingMd
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: qsTr("人物进程"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("仅确认过的事件成为节点；右侧人物卡是节点前后解析出的状态。")
                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                    }
                }
                Rectangle {
                    Layout.preferredWidth: countText.implicitWidth + 16
                    Layout.preferredHeight: 25
                    radius: AppTheme.overlayRadius
                    color: AppTheme.accentContainer
                    border.color: AppTheme.accent
                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.events.length + " 件已确认"
                        color: AppTheme.accent; font.pixelSize: AppTheme.fontSizeCaption
                    }
                }
                CompactButton {
                    objectName: "locateLastCharacterEvent"
                    text: qsTr("定位最后事件");
                    enabled: root.events.length > 0
                    onClicked: root.locateLastEvent()
                }
            }
            RowLayout {
                visible: root.events.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                spacing: AppTheme.spacingNone
                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 425
                    Layout.leftMargin: 10
                    text: qsTr("事件数据")
                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                }
                Text {
                    Layout.preferredWidth: 34
                    text: qsTr("节点")
                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 575
                    Layout.leftMargin: AppTheme.spacingMd
                    text: qsTr("对应人物卡")
                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                }
            }
            Rectangle { visible: root.events.length > 0; Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
            Text {
                visible: root.events.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 14
                text: qsTr("还没有已确认事件。初始资料仍是人物在故事起点的状态；人物出场不会自动产生节点。")
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeBodySmall
                wrapMode: Text.Wrap
            }
            }
            delegate: ColumnLayout {
                    id: eventRow
                    required property int index
                    readonly property var modelData: root.events[index] || ({ beforeState: ({}), afterState: ({}) })
                    objectName: "characterProgressionEvent-" + modelData.id
                    readonly property bool active: root.selectedEventId === modelData.id
                    readonly property var state: active && root.side === "before"
                        ? modelData.beforeState : modelData.afterState
                    width: eventList.width
                    height: implicitHeight
                    spacing: AppTheme.spacingNone
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(eventColumn.implicitHeight + 31,
                                                        eventCard.implicitHeight + 22)
                        spacing: AppTheme.spacingNone
                        ColumnLayout {
                            id: eventColumn
                            Layout.fillWidth: true
                            Layout.preferredWidth: 425
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 14
                            Layout.bottomMargin: 17
                            Layout.rightMargin: AppTheme.spacingSm
                            spacing: 7
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: eventCopy.implicitHeight + 20
                                radius: AppTheme.controlRadius
                                color: eventRow.active ? AppTheme.successContainer : AppTheme.surfaceContainer
                                border.color: eventRow.active ? AppTheme.success : AppTheme.outlineVariant
                                ColumnLayout {
                                    id: eventCopy
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    spacing: AppTheme.spacingXs
                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("第 ") + eventRow.modelData.chapterNumber + " 章 · " + (eventRow.modelData.title || "剧情事件")
                                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: eventRow.modelData.title || "已确认事件"
                                        color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: eventRow.modelData.note || "已确认的剧情事实"
                                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectedEventId = eventRow.modelData.id
                                }
                            }
                            Flow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: childrenRect.height
                                spacing: AppTheme.spacingXs
                                Repeater {
                                    model: root.effectLabels(eventRow.modelData)
                                    delegate: DK.Chip {
                                        required property string modelData
                                        height: 22
                                        text: modelData
                                    }
                                }
                            }
                            Rectangle {
                                visible: eventRow.active
                                Layout.fillWidth: true
                                implicitHeight: impactColumn.implicitHeight + 18
                                radius: AppTheme.radiusSm
                                color: AppTheme.successContainer
                                border.color: AppTheme.success
                                ColumnLayout {
                                    id: impactColumn
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 9
                                    spacing: 5
                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("与此人物有关的变化 · ") + root.effectLabels(eventRow.modelData).length + " 项"
                                        color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: !!eventRow.modelData.note
                                        text: eventRow.modelData.note || ""
                                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                    Repeater {
                                        model: eventRow.active ? root.impactRows(eventRow.modelData) : []
                                        delegate: ColumnLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.topMargin: 3
                                            spacing: 3
                                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                                            Text { Layout.fillWidth: true; text: modelData.label; color: AppTheme.dataBlue; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: AppTheme.spacingXs
                                                Text { Layout.fillWidth: true; text: modelData.before; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                                                DK.Icon { name: "chevronRight"; color: AppTheme.warning; size: AppTheme.iconSizeXs }
                                                Text { Layout.fillWidth: true; text: modelData.after; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true; wrapMode: Text.Wrap }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Item {
                            Layout.preferredWidth: 34
                            Layout.fillHeight: true
                            DK.TimelineNode {
                                anchors.fill: parent
                                active: eventRow.active
                                activeColor: root.eventTone(eventRow.modelData)
                                markerOffset: eventRow.active ? 24 : 25
                                trackStart: eventRow.index === 0 ? 32 : 0
                                trackEnd: eventRow.index === root.events.length - 1 ? 33 : height
                            }
                        }
                        Rectangle {
                            id: eventCard
                            Layout.fillWidth: true
                            Layout.preferredWidth: 575
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 10
                            Layout.bottomMargin: AppTheme.spacingMd
                            Layout.leftMargin: 2
                            implicitHeight: cardContent.implicitHeight + 24
                            radius: AppTheme.controlRadius
                            color: eventRow.active ? AppTheme.successContainer : AppTheme.surfaceContainer
                            border.color: eventRow.active ? AppTheme.success : AppTheme.outlineVariant
                            ColumnLayout {
                                id: cardContent
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: AppTheme.spacingMd
                                spacing: 9
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingSm
                                    Rectangle {
                                        Layout.preferredWidth: 33
                                        Layout.preferredHeight: 33
                                        radius: AppTheme.radiusSm
                                        color: root.pageModel.characterById(root.characterId).color || AppTheme.accent
                                        Text {
                                            anchors.centerIn: parent
                                            text: (eventRow.state.displayName || "?").substring(0, 1)
                                            color: AppTheme.textOnColor; font.pixelSize: AppTheme.fontSizeBody; font.bold: true
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text { text: eventRow.state.displayName || "人物"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                                        Text {
                                            text: eventRow.active ? "实际人物：" + root.pageModel.characterById(root.characterId).title + " · 事件" + (root.side === "before" ? "前" : "后")
                                                  : "此节点后的状态摘要"
                                            color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                                        }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: 37
                                        Layout.preferredHeight: 20
                                        radius: AppTheme.overlayRadius
                                        color: AppTheme.successContainer
                                        border.color: AppTheme.success
                                        Text {
                                            anchors.centerIn: parent
                                            text: eventRow.state.lifeStatus === "deceased" ? "已故" : eventRow.state.disguise ? "伪装" : "存活"
                                            color: AppTheme.success; font.pixelSize: AppTheme.fontSizeMicro
                                        }
                                    }
                                }
                                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                                Rectangle {
                                    visible: eventRow.active
                                    Layout.fillWidth: true
                                    implicitHeight: sourceText.implicitHeight + 14
                                    color: AppTheme.successContainer
                                    Rectangle { width: AppTheme.focusBorderWidth; height: parent.height; color: AppTheme.success }
                                    Text {
                                        id: sourceText
                                        anchors.left: parent.left; anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 9; anchors.rightMargin: 9
                                        text: qsTr("来源：第 ") + eventRow.modelData.chapterNumber + " 章 · " + eventRow.modelData.title
                                        color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                }
                                Rectangle {
                                    visible: eventRow.active
                                    Layout.preferredWidth: sideButtons.implicitWidth + 4
                                    Layout.preferredHeight: 28
                                    radius: AppTheme.radiusSm; color: AppTheme.surfaceContainer; border.color: AppTheme.outlineVariant
                                    Row {
                                        id: sideButtons
                                        anchors.centerIn: parent
                                        spacing: 2
                                        Repeater {
                                            model: ["before", "after"]
                                            delegate: Rectangle {
                                                required property string modelData
                                                width: sideLabel.implicitWidth + 14; height: 22; radius: AppTheme.radiusXs
                                                color: root.side === modelData ? AppTheme.surfaceContainerHigh : "transparent"
                                                Text {
                                                    id: sideLabel
                                                    anchors.centerIn: parent
                                                    text: modelData === "before" ? "事件前" : "事件后"
                                                    color: root.side === modelData ? AppTheme.textOnColor : AppTheme.textSecondary
                                                    font.pixelSize: AppTheme.fontSizeMicro
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.side = modelData }
                                            }
                                        }
                                    }
                                }
                                GridLayout {
                                    visible: !eventRow.active
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 9
                                    ColumnLayout {
                                        spacing: 3
                                        Text { text: qsTr("阶段"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                                        Text { text: eventRow.state.stage || "初始阶段"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                                    }
                                    ColumnLayout {
                                        spacing: 3
                                        Text { text: qsTr("状态"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                                        Text { text: eventRow.state.state || "初始状态"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                                    }
                                }
                                ColumnLayout {
                                    visible: eventRow.active
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingNone
                                    Repeater {
                                        model: eventRow.active
                                            ? [{ key: "stage", label: "剧情阶段" }, { key: "state", label: "此刻状态" },
                                               { key: "identity", label: "身份信息" }] : []
                                        delegate: ColumnLayout {
                                            id: statusField
                                            required property var modelData
                                            readonly property var fieldSource: eventRow.state.sources
                                                ? eventRow.state.sources[modelData.key] : null
                                            readonly property bool hasSource: !!(fieldSource && fieldSource.chapterId && fieldSource.id)
                                            Layout.fillWidth: true
                                            spacing: AppTheme.spacingNone
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 27
                                                spacing: 6
                                                Text { Layout.preferredWidth: 75; text: modelData.label; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: root.display(eventRow.state[modelData.key])
                                                    color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true; wrapMode: Text.Wrap
                                                }
                                                Text {
                                                    visible: !statusField.hasSource
                                                    text: qsTr("起点")
                                                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro
                                                }
                                                SourceLinkButton {
                                                    Layout.preferredWidth: 60
                                                    visible: statusField.hasSource
                                                    text: root.sourceLabel(statusField.fieldSource)
                                                    onClicked: UiState.openEventSource(statusField.fieldSource.chapterId,
                                                                                           statusField.fieldSource.id)
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; z:-1; color: AppTheme.outlineVariant }
                                        }
                                    }
                                }
                                RowLayout {
                                    visible: eventRow.active
                                    Layout.topMargin: 5
                                    DK.Icon {
                                        name: root.detailState === CharacterProgressionPane.DetailsExpanded
                                              ? "chevronDown" : "chevronRight"
                                        color: AppTheme.dataGreen; size: AppTheme.iconSizeXs
                                    }
                                    Text { text: qsTr("完整人物卡 · 关系、道具与认知"); color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption }
                                    TapHandler {
                                        onTapped: root.detailState = root.detailState === CharacterProgressionPane.DetailsExpanded
                                                  ? CharacterProgressionPane.DetailsCollapsed
                                                  : CharacterProgressionPane.DetailsExpanded
                                    }
                                }
                                ColumnLayout {
                                    visible: eventRow.active && root.detailState === CharacterProgressionPane.DetailsExpanded
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingNone
                                    Text { text: qsTr("人物资料"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true; Layout.topMargin: 10 }
                                    Repeater {
                                        model: eventRow.active && root.detailState === CharacterProgressionPane.DetailsExpanded ? root.fields : []
                                        delegate: ColumnLayout {
                                            id: detailField
                                            required property var modelData
                                            readonly property var fieldSource: eventRow.state.sources
                                                ? eventRow.state.sources[modelData.key] : null
                                            readonly property bool hasSource: !!(fieldSource && fieldSource.chapterId && fieldSource.id)
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; z:-1; color: AppTheme.outlineVariant }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { Layout.fillWidth: true; text: modelData.label; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                                                Text {
                                                    visible: !detailField.hasSource
                                                    text: qsTr("起点")
                                                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro
                                                }
                                                SourceLinkButton {
                                                    visible: detailField.hasSource
                                                    Layout.preferredWidth: 60
                                                    text: root.sourceLabel(detailField.fieldSource)
                                                    onClicked: UiState.openEventSource(detailField.fieldSource.chapterId,
                                                                                           detailField.fieldSource.id)
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.display(eventRow.state[modelData.key])
                                                color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
                                            }
                                        }
                                    }
                                    Repeater {
                                        model: eventRow.active && root.detailState === CharacterProgressionPane.DetailsExpanded
                                            ? [{ key: "relations", label: "并存关系" }, { key: "items", label: "重要道具" },
                                               { key: "abilities", label: "已解锁能力" }, { key: "knowledge", label: "身份认知" }] : []
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.topMargin: AppTheme.spacingSm
                                            Text { Layout.preferredWidth: 80; text: modelData.label; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.extraText(modelData.key, eventRow.state,
                                                     root.eventPoint(eventRow.modelData, root.side))
                                                color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; z:-1; color: AppTheme.outlineVariant }
                }
        }
    }
}
