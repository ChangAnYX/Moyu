import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "characterProgressionPane"
    readonly property int revision: AppController.storyRevision
    property string characterId: ""
    signal relationshipRequested(string id)
    property var events: revision >= 0 && characterId ? AppController.storyEvents("character", characterId) : []
    property string selectedEventId: ""
    property string side: "after"
    property bool compareMode: false
    property bool detailsOpen: true
    readonly property var selectedEvent: events.find(event => event.id === selectedEventId) || null
    readonly property var positions: [{ label: "故事起点", point: { chapterId: "__start__" } }]
                                     .concat(events.map(event => ({
                                         label: "第 " + event.chapterNumber + " 章 · " + event.title,
                                         point: eventPoint(event, "after")
                                     }))).concat([{ label: "最新位置", point: { chapterId: "__latest__" } }])
    readonly property var shownPoint: selectedEvent ? eventPoint(selectedEvent, side) : { chapterId: "__latest__" }
    readonly property var shownState: revision >= 0 ? AppController.characterState(characterId, shownPoint) : ({})
    readonly property var beforeState: revision >= 0 ? AppController.characterState(
        characterId, selectedEvent ? eventPoint(selectedEvent, "before") : { chapterId: "__latest__" }) : ({})
    readonly property var afterState: revision >= 0 ? AppController.characterState(
        characterId, selectedEvent ? eventPoint(selectedEvent, "after") : { chapterId: "__latest__" }) : ({})
    readonly property var compareLeft: revision >= 0 && compareMode
        ? AppController.characterState(characterId, positions[Math.max(0, leftChoice.currentIndex)].point) : ({})
    readonly property var compareRight: revision >= 0 && compareMode
        ? AppController.characterState(characterId, positions[Math.max(0, rightChoice.currentIndex)].point) : ({})
    readonly property var fields: [
        { key: "appearance", label: "外貌" }, { key: "physique", label: "身材 / 体态" },
        { key: "personality", label: "性格" }, { key: "speech", label: "说话方式" },
        { key: "identity", label: "身份信息" }, { key: "habits", label: "行为习惯" },
        { key: "background", label: "背景经历" }, { key: "ability", label: "能力 / 特长" },
        { key: "readerKnowledge", label: "读者认知" }, { key: "tags", label: "标签" }
    ]

    function eventPoint(event, eventSide) {
        return { chapterId: event.chapterId, sceneId: event.sceneId || "",
                 beatId: event.beatId || "", order: event.order, side: eventSide }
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
        if (value === "misinformed") return "被误导"
        return String(value)
    }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return "起点"
        const chapter = AppController.chapterById(source.chapterId)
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
            else if (effect.type === "capability") result.push("能力")
            else if (effect.type === "death") result.push("生命状态")
            else if (effect.type === "knowledge") result.push("身份认知")
        }
        return [...new Set(result)]
    }
    function extraText(key, state, point) {
        if (key === "items") return (state.items || []).map(item => item.name).join("、") || "无"
        if (key === "abilities") return (state.capabilityCatalog || [])
            .filter(item => state.abilityStates && state.abilityStates[item.id])
            .map(item => item.name).join("、") || "无"
        if (key === "knowledge") return Object.keys(state.knowledgeByChar || {})
            .map(id => (AppController.characterState(id, point).displayName || id) + "：" + display(state.knowledgeByChar[id]))
            .join("；") || "无"
        return AppController.relationTypes()
            .filter(item => (item.fromType === "character" && item.from === characterId)
                         || (item.toType === "character" && item.to === characterId))
            .filter(item => AppController.relationState(item.id, point).active)
            .map(item => item.label + "（" + AppController.relationState(item.id, point).state + "）")
            .join("；") || "无"
    }
    onCharacterIdChanged: selectedEventId = events.length ? events[events.length - 1].id : ""
    onEventsChanged: {
        if (selectedEventId && !events.some(event => event.id === selectedEventId))
            selectedEventId = events.length ? events[events.length - 1].id : ""
    }

    QScrollView {
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 14
                spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: "人物进程"; color: Appearance.text; font.pixelSize: 14; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: "仅确认过的事件成为节点；右侧人物卡是节点前后解析出的状态。"
                        color: Appearance.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                    }
                }
                Rectangle {
                    Layout.preferredWidth: countText.implicitWidth + 16
                    Layout.preferredHeight: 25
                    radius: 12
                    color: "#26394d"
                    border.color: "#4a6782"
                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.events.length + " 件已确认"
                        color: "#9dccff"; font.pixelSize: 10
                    }
                }
                QButton {
                    text: "定位最后事件"; compact: true
                    enabled: root.events.length > 0
                    onClicked: root.selectedEventId = root.events[root.events.length - 1].id
                }
                QButton {
                    text: "对比位置"; compact: true
                    onClicked: root.compareMode = !root.compareMode
                }
            }
            RowLayout {
                visible: root.events.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 425
                    Layout.leftMargin: 10
                    text: "事件数据"
                    color: Appearance.dim; font.pixelSize: 10
                }
                Text {
                    Layout.preferredWidth: 34
                    text: "节点"
                    color: Appearance.dim; font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 575
                    Layout.leftMargin: 12
                    text: "对应人物卡"
                    color: Appearance.dim; font.pixelSize: 10
                }
            }
            Rectangle { visible: root.events.length > 0; Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#40535b" }
            Text {
                visible: root.events.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 14
                text: "还没有已确认事件。初始资料仍是人物在故事起点的状态；人物出场不会自动产生节点。"
                color: Appearance.muted
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
            Repeater {
                model: root.events
                delegate: ColumnLayout {
                    id: eventRow
                    required property var modelData
                    readonly property bool active: root.selectedEventId === modelData.id
                    readonly property var state: AppController.characterState(root.characterId,
                                                        root.eventPoint(modelData, active ? root.side : "after"))
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 425
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 14
                            Layout.bottomMargin: 17
                            Layout.rightMargin: 8
                            spacing: 7
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: eventCopy.implicitHeight + 20
                                radius: 5
                                color: eventRow.active ? "#314a46" : "#29363c"
                                border.color: eventRow.active ? "#8ebfad" : "#43545b"
                                ColumnLayout {
                                    id: eventCopy
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    spacing: 4
                                    Text {
                                        Layout.fillWidth: true
                                        text: "第 " + eventRow.modelData.chapterNumber + " 章 · " + (eventRow.modelData.title || "剧情事件")
                                        color: "#a8d0d4"; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: eventRow.modelData.title || "已确认事件"
                                        color: Appearance.text; font.pixelSize: 12; font.bold: true; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: eventRow.modelData.note || "已确认的剧情事实"
                                        color: Appearance.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.selectedEventId = eventRow.modelData.id; root.compareMode = false }
                                }
                            }
                            Flow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: childrenRect.height
                                spacing: 4
                                Repeater {
                                    model: root.effectLabels(eventRow.modelData)
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: chipLabel.implicitWidth + 12
                                        height: 22
                                        radius: 3
                                        color: "#344149"
                                        border.color: "#52626a"
                                        Text {
                                            id: chipLabel
                                            anchors.centerIn: parent
                                            text: modelData
                                            color: "#c9d9dc"; font.pixelSize: 10
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                visible: eventRow.active
                                Layout.fillWidth: true
                                implicitHeight: impactText.implicitHeight + 18
                                radius: 4
                                color: "#293e3b"
                                border.color: "#54736c"
                                Text {
                                    id: impactText
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 9
                                    text: "与此人物有关的变化 · " + root.effectLabels(eventRow.modelData).length + " 项\n"
                                          + (eventRow.modelData.note || "可查看此节点的前后状态。")
                                    color: "#c7e6d5"
                                    font.pixelSize: 10
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                        Item {
                            Layout.preferredWidth: 34
                            Layout.fillHeight: true
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; width: 2; color: "#5f8889" }
                            Rectangle {
                                width: 13; height: 13; radius: 7
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 27
                                color: "#83dbb2"
                                border.color: "#26333a"; border.width: 3
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 575
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 10
                            Layout.bottomMargin: 12
                            Layout.leftMargin: 2
                            implicitHeight: cardContent.implicitHeight + 24
                            radius: 5
                            color: eventRow.active ? "#30423f" : "#29373a"
                            border.color: eventRow.active ? "#83ae9e" : "#486064"
                            ColumnLayout {
                                id: cardContent
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 9
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Rectangle {
                                        Layout.preferredWidth: 33
                                        Layout.preferredHeight: 33
                                        radius: 4
                                        color: AppController.characterById(root.characterId).color || Appearance.blue
                                        Text {
                                            anchors.centerIn: parent
                                            text: (eventRow.state.displayName || "?").substring(0, 1)
                                            color: "white"; font.pixelSize: 12; font.bold: true
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text { text: eventRow.state.displayName || "人物"; color: Appearance.text; font.pixelSize: 12; font.bold: true }
                                        Text {
                                            text: eventRow.active ? "实际人物：" + AppController.characterById(root.characterId).title + " · 事件" + (root.side === "before" ? "前" : "后")
                                                  : "此节点后的状态摘要"
                                            color: Appearance.dim; font.pixelSize: 10
                                        }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: 37
                                        Layout.preferredHeight: 20
                                        radius: 10
                                        color: "#29443b"
                                        border.color: "#507e68"
                                        Text {
                                            anchors.centerIn: parent
                                            text: eventRow.state.lifeStatus === "deceased" ? "已故" : eventRow.state.disguise ? "伪装" : "存活"
                                            color: "#9de4c2"; font.pixelSize: 9
                                        }
                                    }
                                }
                                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#485a5b" }
                                Text {
                                    visible: eventRow.active
                                    Layout.fillWidth: true
                                    text: "来源：第 " + eventRow.modelData.chapterNumber + " 章 · " + eventRow.modelData.title
                                    color: "#c2ded3"; font.pixelSize: 10; wrapMode: Text.Wrap
                                }
                                RowLayout {
                                    visible: eventRow.active
                                    spacing: 2
                                    Repeater {
                                        model: ["before", "after"]
                                        delegate: QButton {
                                            required property string modelData
                                            text: modelData === "before" ? "事件前" : "事件后"
                                            compact: true
                                            Layout.preferredHeight: 25
                                            onClicked: root.side = modelData
                                        }
                                    }
                                }
                                GridLayout {
                                    visible: !eventRow.active
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 9
                                    Text { text: "阶段"; color: "#9fbcb9"; font.pixelSize: 10 }
                                    Text { text: "状态"; color: "#9fbcb9"; font.pixelSize: 10 }
                                    Text { text: eventRow.state.stage || "初始阶段"; color: Appearance.text; font.pixelSize: 11; font.bold: true }
                                    Text { text: eventRow.state.state || "初始状态"; color: Appearance.text; font.pixelSize: 11; font.bold: true }
                                }
                                ColumnLayout {
                                    visible: eventRow.active
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Repeater {
                                        model: [{ key: "stage", label: "剧情阶段" }, { key: "state", label: "此刻状态" },
                                                { key: "identity", label: "身份信息" }]
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 28
                                            Text { Layout.preferredWidth: 75; text: modelData.label; color: "#aac5be"; font.pixelSize: 10 }
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.display(eventRow.state[modelData.key])
                                                color: Appearance.text; font.pixelSize: 11; font.bold: true; wrapMode: Text.Wrap
                                            }
                                            QButton {
                                                text: root.sourceLabel(eventRow.state.sources ? eventRow.state.sources[modelData.key] : null)
                                                compact: true
                                                Layout.preferredHeight: 23
                                                onClicked: {
                                                    const source = eventRow.state.sources ? eventRow.state.sources[modelData.key] : null
                                                    if (source) AppController.openEventSource(source.chapterId, source.id)
                                                }
                                            }
                                        }
                                    }
                                }
                                QButton {
                                    visible: eventRow.active
                                    text: root.detailsOpen ? "完整人物卡 · 关系、道具与认知  ▾" : "完整人物卡 · 关系、道具与认知  ▸"
                                    compact: true
                                    onClicked: root.detailsOpen = !root.detailsOpen
                                }
                                ColumnLayout {
                                    visible: eventRow.active && root.detailsOpen
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Repeater {
                                        model: root.fields
                                        delegate: ColumnLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#425651" }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { Layout.fillWidth: true; text: modelData.label; color: "#adcbc2"; font.pixelSize: 10 }
                                                QButton {
                                                    text: root.sourceLabel(eventRow.state.sources ? eventRow.state.sources[modelData.key] : null)
                                                    compact: true
                                                    Layout.preferredHeight: 22
                                                    onClicked: {
                                                        const source = eventRow.state.sources ? eventRow.state.sources[modelData.key] : null
                                                        if (source) AppController.openEventSource(source.chapterId, source.id)
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.display(eventRow.state[modelData.key])
                                                color: Appearance.text; font.pixelSize: 11; wrapMode: Text.Wrap
                                            }
                                        }
                                    }
                                    Repeater {
                                        model: [{ key: "relations", label: "并存关系" }, { key: "items", label: "重要道具" },
                                                { key: "abilities", label: "已解锁能力" }, { key: "knowledge", label: "身份认知" }]
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.topMargin: 8
                                            Text { Layout.preferredWidth: 80; text: modelData.label; color: "#adcbc2"; font.pixelSize: 10 }
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.extraText(modelData.key, eventRow.state,
                                                     root.eventPoint(eventRow.modelData, root.side))
                                                color: Appearance.text; font.pixelSize: 11; wrapMode: Text.Wrap
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#3b4a51" }
                }
            }
            Rectangle {
                visible: root.compareMode
                Layout.fillWidth: true
                Layout.topMargin: 15
                implicitHeight: compareContent.implicitHeight + 28
                radius: 5
                color: "#263139"
                border.color: "#40505b"
                ColumnLayout {
                    id: compareContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 9
                    Text { text: "双位置状态对比"; color: Appearance.text; font.pixelSize: 12; font.bold: true }
                    RowLayout {
                        Layout.fillWidth: true
                        QComboBox { id: leftChoice; Layout.fillWidth: true; model: root.positions; textRole: "label"; currentIndex: 0 }
                        Text { text: "→"; color: Appearance.dim }
                        QComboBox { id: rightChoice; Layout.fillWidth: true; model: root.positions; textRole: "label"; currentIndex: Math.max(0, root.positions.length - 1) }
                    }
                    Repeater {
                        model: root.fields.filter(field => String(root.compareLeft[field.key] || "") !== String(root.compareRight[field.key] || ""))
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Text { Layout.preferredWidth: 90; text: modelData.label; color: "#bed6db"; font.pixelSize: 10 }
                            Text { Layout.fillWidth: true; text: root.display(root.compareLeft[modelData.key]); color: Appearance.text; font.pixelSize: 10; wrapMode: Text.Wrap }
                            Text { Layout.fillWidth: true; text: root.display(root.compareRight[modelData.key]); color: Appearance.text; font.pixelSize: 10; wrapMode: Text.Wrap }
                        }
                    }
                }
            }
        }
    }
}
