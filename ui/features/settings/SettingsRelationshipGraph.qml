import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "relationshipGraphPane"
    readonly property int revision: AppController.storyRevision
    Layout.fillWidth: true
    Layout.fillHeight: true
    property string focusKey: ""
    signal characterRequested(string id)
    signal loreRequested(string id)
    property var nodes: revision >= 0 ? AppController.storyNodes().map(node => node.type === "character"
        ? Object.assign({}, node, { title: AppController.characterState(node.id, point).displayName || node.title })
        : node) : []
    property var relations: revision >= 0 ? AppController.relationTypes() : []
    property var events: revision >= 0 ? AppController.storyEvents("relation", "") : []
    property string selectedEventId: ""
    property string timelineAnchor: "latest"
    property string side: "after"
    property string selectedNodeKey: ""
    property string selectedRelationId: ""
    property bool createOpen: false
    property bool catalogOpen: false
    readonly property var selectedEvent: events.find(event => event.id === selectedEventId) || null
    readonly property var point: selectedEvent
        ? { chapterId: selectedEvent.chapterId, sceneId: selectedEvent.sceneId || "",
            beatId: selectedEvent.beatId || "", order: selectedEvent.order, side: side }
        : { chapterId: timelineAnchor === "start" ? "__start__" : "__latest__" }
    readonly property var activeEdges: relations.filter(relation => AppController.relationState(relation.id, point).active)
    readonly property var selectedRelation: relations.find(relation => relation.id === selectedRelationId) || null
    readonly property var selectedNode: nodes.find(node => node.key === selectedNodeKey) || null
    readonly property var selectedState: selectedRelation ? AppController.relationState(selectedRelation.id, point) : ({})
    readonly property real graphWidth: 1100
    readonly property real graphHeight: Math.max(620, 620 + Math.max(0, nodes.length - 12) * 25)
    readonly property var graphPositions: {
        const entries = nodes
        const width = graphWidth, height = graphHeight
        const centerX = width / 2, centerY = height / 2
        const people = entries.filter(node => node.type === "character")
        const lore = entries.filter(node => node.type === "lore")
        const positions = {}
        function place(items, rx, ry, phase) {
            for (let index = 0; index < items.length; ++index) {
                const angle = phase + Math.PI * 2 * index / Math.max(items.length, 1)
                positions[items[index].key] = {
                    x: centerX + rx * Math.cos(angle), y: centerY + ry * Math.sin(angle)
                }
            }
        }
        place(people, people.length === 1 ? 0 : Math.min(300, 205 + people.length * 15),
              people.length === 1 ? 0 : Math.min(190, 140 + people.length * 12), -Math.PI / 2)
        place(lore, Math.min(440, 370 + lore.length * 15),
              lore.length === 2 ? 0 : height / 2 - 118,
              lore.length === 2 ? 0 : -Math.PI / 2 + 0.34)
        for (let step = 0; step < 48; ++step)
            for (let i = 0; i < entries.length; ++i)
                for (let j = i + 1; j < entries.length; ++j) {
                    const a = positions[entries[i].key], b = positions[entries[j].key]
                    const dx = b.x - a.x, dy = b.y - a.y
                    const distance = Math.max(1, Math.hypot(dx, dy))
                    if (distance >= 124) continue
                    const force = (124 - distance) * 0.12
                    const nx = dx / distance, ny = dy / distance
                    a.x = Math.max(72, Math.min(width - 72, a.x - nx * force))
                    a.y = Math.max(70, Math.min(height - 82, a.y - ny * force))
                    b.x = Math.max(72, Math.min(width - 72, b.x + nx * force))
                    b.y = Math.max(70, Math.min(height - 82, b.y + ny * force))
                }
        return positions
    }
    function nodeX(index) { return graphPositions[nodes[index].key]?.x || graphWidth / 2 }
    function nodeY(index) { return graphPositions[nodes[index].key]?.y || graphHeight / 2 }
    function nodeIndex(type, id) { return nodes.findIndex(node => node.type === type && node.id === id) }
    readonly property var edgeSegments: {
        const pairs = {}
        for (const relation of activeEdges) {
            const from = nodeIndex(relation.fromType || "character", relation.from)
            const to = nodeIndex(relation.toType || "character", relation.to)
            if (from < 0 || to < 0) continue
            const pair = [from, to].sort((a, b) => a - b).join(":")
            if (!pairs[pair]) pairs[pair] = []
            pairs[pair].push(relation.id)
        }
        const segments = []
        for (const relation of activeEdges) {
            const from = nodeIndex(relation.fromType || "character", relation.from)
            const to = nodeIndex(relation.toType || "character", relation.to)
            if (from < 0 || to < 0) continue
            const dx = nodeX(to) - nodeX(from), dy = nodeY(to) - nodeY(from)
            const length = Math.max(1, Math.hypot(dx, dy))
            const nx = dx / length, ny = dy / length
            const pair = [from, to].sort((a, b) => a - b).join(":")
            const group = pairs[pair]
            const offset = (group.indexOf(relation.id) - (group.length - 1) / 2) * 58
            const sign = from < to ? 1 : -1
            const ox = -ny * offset * sign, oy = nx * offset * sign
            segments.push({
                id: relation.id, label: relation.label || "关联", direction: relation.direction,
                fromX: nodeX(from) + nx * 39 + ox, fromY: nodeY(from) + ny * 39 + oy,
                toX: nodeX(to) - nx * 42 + ox, toY: nodeY(to) - ny * 42 + oy,
                dx, dy, length
            })
        }
        return segments
    }
    function selectRelation(id) { selectedRelationId = id; selectedNodeKey = "" }
    function selectNode(key) { selectedNodeKey = key; selectedRelationId = "" }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return "故事起点"
        return "第 " + (AppController.chapterById(source.chapterId).number || "?") + " 章 · " + source.title
    }
    function nodeColor(node, index) {
        if (node.type === "character") return ["#4a91c6", "#549b91", "#8975ba", "#b87578", "#668db7"][index % 5]
        return ["#bc8b62", "#a77974", "#8d9789", "#b09a66"][nodes.slice(0, index).filter(item => item.type === "lore").length % 4]
    }
    onFocusKeyChanged: if (focusKey) selectNode(focusKey)
    onEdgeSegmentsChanged: linkCanvas.requestPaint()
    onSelectedRelationIdChanged: linkCanvas.requestPaint()

    QScrollView {
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 3
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: "RELATIONSHIP GRAPH"; color: Appearance.blue; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
                    Text { text: "关系图"; color: Appearance.text; font.pixelSize: 19; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: "人物与世界设定同为节点；连线只表示此位置已建立的并存关系。"
                        color: Appearance.muted; font.pixelSize: 11; wrapMode: Text.Wrap
                    }
                }
                RowLayout {
                    spacing: 6
                    Text { text: "● 人物"; color: Appearance.muted; font.pixelSize: 10 }
                    Text { text: "● 设定"; color: "#bc8b62"; font.pixelSize: 10 }
                    QButton {
                        text: "建立关系类型 →"
                        compact: true
                        onClicked: root.createOpen = true
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 39
                radius: 7
                color: "#26343a"
                border.color: "#40545a"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    Text { text: "当前查看位置"; color: "#a4bec1"; font.pixelSize: 10 }
                    Text {
                        Layout.fillWidth: true
                        text: root.selectedEvent ? "第 " + root.selectedEvent.chapterNumber + " 章 · " + root.selectedEvent.title
                              + (root.side === "before" ? " · 事件前" : " · 事件后")
                              : root.timelineAnchor === "start" ? "故事起点" : "最新位置"
                        color: Appearance.text; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight
                    }
                    RowLayout {
                        visible: !!root.selectedEvent
                        spacing: 3
                        QButton { text: "事件前"; compact: true; Layout.preferredHeight: 25; onClicked: root.side = "before" }
                        QButton { text: "事件后"; compact: true; Layout.preferredHeight: 25; onClicked: root.side = "after" }
                    }
                    Text {
                        text: root.activeEdges.length + " 条生效关系 · " + root.nodes.length + " 个节点"
                        color: Appearance.muted; font.pixelSize: 10
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.graphHeight
                radius: 7
                color: "#202d34"
                border.color: "#47606a"
                clip: true
                Flickable {
                    id: graphViewport
                    anchors.fill: parent
                    anchors.margins: 1
                    clip: true
                    contentWidth: Math.max(root.graphWidth, width)
                    contentHeight: root.graphHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Item {
                        x: Math.max(0, (graphViewport.width - root.graphWidth) / 2)
                        width: root.graphWidth
                        height: root.graphHeight
                        Canvas {
                            id: linkCanvas
                            objectName: "relationshipLinkCanvas"
                            anchors.fill: parent
                            Component.onCompleted: requestPaint()
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onVisibleChanged: if (visible) requestPaint()
                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.fillStyle = "#42545a"
                                for (let x = 0; x < width; x += 24)
                                    for (let y = 0; y < height; y += 24)
                                        ctx.fillRect(x, y, 1, 1)
                                for (const segment of root.edgeSegments) {
                                    ctx.beginPath()
                                    ctx.moveTo(segment.fromX, segment.fromY)
                                    ctx.lineTo(segment.toX, segment.toY)
                                    ctx.strokeStyle = segment.id === root.selectedRelationId ? "#e1b478" : "#718991"
                                    ctx.lineWidth = segment.id === root.selectedRelationId ? 3.5 : 2.2
                                    ctx.stroke()
                                    const arrow = (x, y, forward) => {
                                        const nx = segment.dx / segment.length * forward
                                        const ny = segment.dy / segment.length * forward
                                        ctx.beginPath()
                                        ctx.moveTo(x, y)
                                        ctx.lineTo(x - nx * 11 - ny * 5, y - ny * 11 + nx * 5)
                                        ctx.lineTo(x - nx * 11 + ny * 5, y - ny * 11 - nx * 5)
                                        ctx.closePath()
                                        ctx.fillStyle = ctx.strokeStyle
                                        ctx.fill()
                                    }
                                    arrow(segment.toX, segment.toY, 1)
                                    if (segment.direction !== "forward")
                                        arrow(segment.fromX, segment.fromY, -1)
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: mouse => {
                                    let nearest = "", distance = 17
                                    for (const segment of root.edgeSegments) {
                                        const dx = segment.toX - segment.fromX
                                        const dy = segment.toY - segment.fromY
                                        const t = Math.max(0, Math.min(1,
                                            ((mouse.x - segment.fromX) * dx + (mouse.y - segment.fromY) * dy)
                                            / Math.max(1, dx * dx + dy * dy)))
                                        const d = Math.hypot(mouse.x - segment.fromX - t * dx,
                                                             mouse.y - segment.fromY - t * dy)
                                        if (d < distance) { distance = d; nearest = segment.id }
                                    }
                                    if (nearest) root.selectRelation(nearest)
                                }
                            }
                        }
                        Repeater {
                            model: root.edgeSegments
                            delegate: Rectangle {
                                id: edgeLabel
                                required property var modelData
                                x: (modelData.fromX + modelData.toX) / 2 - width / 2
                                y: (modelData.fromY + modelData.toY) / 2 - height / 2
                                width: Math.min(125, labelText.implicitWidth + 20)
                                height: 26
                                radius: 12
                                color: root.selectedRelationId === modelData.id ? "#594737" : "#263940"
                                border.color: root.selectedRelationId === modelData.id ? "#d4aa72" : "#5b7076"
                                Text {
                                    id: labelText
                                    anchors.centerIn: parent
                                    text: edgeLabel.modelData.label.length > 8 ? edgeLabel.modelData.label.slice(0, 7) + "…" : edgeLabel.modelData.label
                                    color: "#e1e9e8"; font.pixelSize: 12; font.bold: true
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectRelation(edgeLabel.modelData.id) }
                            }
                        }
                        Repeater {
                            model: root.nodes
                            delegate: Item {
                                id: graphNode
                                required property var modelData
                                required property int index
                                x: root.nodeX(index) - 66
                                y: root.nodeY(index) - 49
                                width: 132
                                height: 136
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 0
                                    width: 98; height: 98; radius: 49
                                    color: "transparent"
                                    border.width: 3
                                    border.color: root.selectedNodeKey === graphNode.modelData.key ? "#e3b779" : "transparent"
                                }
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 13
                                    width: 72; height: 72; radius: 36
                                    color: root.nodeColor(graphNode.modelData, graphNode.index)
                                    border.width: 2
                                    border.color: graphNode.modelData.type === "lore" ? "#e0c19b" : "#b9d2d3"
                                    Text {
                                        anchors.centerIn: parent
                                        text: graphNode.modelData.type === "lore" ? (graphNode.modelData.icon || "◇")
                                              : String(graphNode.modelData.title || "?").slice(0, 1)
                                        color: "#f9faf8"; font.pixelSize: 27; font.bold: true
                                    }
                                }
                                Rectangle {
                                    x: 0; y: 91
                                    width: 132; height: 28; radius: 8
                                    color: root.selectedNodeKey === graphNode.modelData.key ? "#514437" : "#25343a"
                                    border.color: root.selectedNodeKey === graphNode.modelData.key ? "#d5ac76" : "#667a7d"
                                    Text {
                                        anchors.centerIn: parent
                                        text: graphNode.modelData.title || "对象"
                                        color: "#f0f5f3"; font.pixelSize: 13; font.bold: true
                                        elide: Text.ElideRight
                                        width: parent.width - 10
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                }
                                Text {
                                    x: 0; y: 123
                                    width: 132
                                    text: graphNode.modelData.kind || (graphNode.modelData.type === "lore" ? "世界设定" : "人物")
                                    color: "#a5bbbd"; font.pixelSize: 10
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectNode(graphNode.modelData.key) }
                            }
                        }
                    }
                }
                Rectangle {
                    visible: root.activeEdges.length === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 17
                    implicitWidth: noLinks.implicitWidth + 22
                    height: 28
                    radius: 6
                    color: "#27363c"
                    border.color: "#4d6066"
                    Text {
                        id: noLinks
                        anchors.centerIn: parent
                        text: "此位置还没有已建立的关系。人物和设定仍可作为节点查看。"
                        color: "#bbcbce"; font.pixelSize: 10
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 89
                radius: 7
                color: "#263139"
                border.color: "#405259"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 5
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "已确认的关系变化"; color: Appearance.text; font.pixelSize: 11; font.bold: true }
                        Text { text: "只按事件出现，不按每章占位"; color: Appearance.muted; font.pixelSize: 10 }
                    }
                    ListView {
                        id: eventTimeline
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        orientation: ListView.Horizontal
                        spacing: 0
                        clip: true
                        model: [{ id: "start", title: "故事起点" }]
                               .concat(root.events).concat([{ id: "latest", title: "最新位置" }])
                        delegate: Rectangle {
                            id: timePoint
                            required property var modelData
                            width: 165
                            height: eventTimeline.height
                            color: root.selectedEventId === modelData.id
                                   || (!root.selectedEventId && root.timelineAnchor === modelData.id) ? "#354039" : "transparent"
                            Rectangle {
                                anchors.top: parent.top
                                width: parent.width
                                height: 2
                                color: root.selectedEventId === modelData.id ? "#d4ae78" : "#53666b"
                            }
                            Rectangle {
                                x: 13; y: 0; width: 7; height: 7; radius: 4
                                color: root.selectedEventId === modelData.id ? "#e1b478" : "#869e9d"
                            }
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                anchors.topMargin: 13
                                spacing: 3
                                Text {
                                    text: timePoint.modelData.chapterNumber ? "第 " + timePoint.modelData.chapterNumber + " 章" : ""
                                    color: "#a8c3c3"; font.pixelSize: 9
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: timePoint.modelData.title
                                    color: Appearance.text; font.pixelSize: 10; font.bold: true
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (timePoint.modelData.id === "start" || timePoint.modelData.id === "latest") {
                                        root.selectedEventId = ""
                                        root.timelineAnchor = timePoint.modelData.id
                                    } else {
                                        root.selectedEventId = timePoint.modelData.id
                                        root.side = "after"
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: catalogContents.implicitHeight + 20
                radius: 7
                color: "#263139"
                border.color: "#405259"
                ColumnLayout {
                    id: catalogContents
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8
                    QButton {
                        text: (root.catalogOpen ? "▾" : "▸") + " 所有关系类型 · " + root.relations.length
                        compact: true
                        onClicked: root.catalogOpen = !root.catalogOpen
                    }
                    Flow {
                        visible: root.catalogOpen
                        Layout.fillWidth: true
                        Layout.preferredHeight: childrenRect.height
                        spacing: 7
                        Repeater {
                            model: root.catalogOpen ? root.relations : []
                            delegate: QButton {
                                required property var modelData
                                readonly property var state: AppController.relationState(modelData.id, root.point)
                                text: modelData.label + " · " + (state.active ? "生效" : state.lastNode ? "已结束" : "尚未建立")
                                compact: true
                                primary: root.selectedRelationId === modelData.id
                                onClicked: root.selectRelation(modelData.id)
                            }
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 24
                spacing: 12
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 650
                    Layout.alignment: Qt.AlignTop
                    implicitHeight: inspectorContents.implicitHeight + 26
                    radius: 7
                    color: "#28343b"
                    border.color: "#43565b"
                    ColumnLayout {
                        id: inspectorContents
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 13
                        spacing: 9
                        Text { text: "关系详情"; color: "#b9cecb"; font.pixelSize: 10; font.bold: true }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#42545a" }
                        Text {
                            text: root.selectedNode ? root.selectedNode.title : root.selectedRelation ? root.selectedRelation.label : "选择节点或连线"
                            color: Appearance.text; font.pixelSize: 16; font.bold: true
                        }
                        Text {
                            visible: !!root.selectedRelation
                            Layout.fillWidth: true
                            text: root.selectedRelation
                                ? (root.nodes.find(node => node.type === (root.selectedRelation.fromType || "character") && node.id === root.selectedRelation.from)?.title || "?")
                                  + (root.selectedRelation.direction === "forward" ? " → " : " ↔ ")
                                  + (root.nodes.find(node => node.type === (root.selectedRelation.toType || "character") && node.id === root.selectedRelation.to)?.title || "?")
                                : ""
                            color: Appearance.muted; font.pixelSize: 11; wrapMode: Text.Wrap
                        }
                        Rectangle {
                            visible: !!root.selectedRelation
                            Layout.fillWidth: true
                            implicitHeight: currentStatus.implicitHeight + 20
                            radius: 6
                            color: "#223038"
                            border.color: "#455b61"
                            ColumnLayout {
                                id: currentStatus
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                spacing: 3
                                Text { text: "此刻状态"; color: "#a2c1c0"; font.pixelSize: 10 }
                                Text {
                                    text: root.selectedState.active ? root.selectedState.state : root.selectedState.lastNode ? "已结束" : "尚未建立"
                                    color: Appearance.text; font.pixelSize: 14; font.bold: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.selectedState.note || "尚无关系说明"
                                    color: Appearance.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                                }
                            }
                        }
                        QButton {
                            visible: !!root.selectedRelation && !!root.selectedState.lastNode
                            text: "来源 · " + root.sourceLabel(root.selectedState.lastNode)
                            compact: true
                            onClicked: AppController.openEventSource(root.selectedState.lastNode.chapterId, root.selectedState.lastNode.id)
                        }
                        Repeater {
                            model: root.selectedRelation ? AppController.storyEvents("relation", root.selectedRelation.id) : []
                            delegate: QButton {
                                required property var modelData
                                Layout.fillWidth: true
                                text: "第 " + modelData.chapterNumber + " 章 · " + modelData.title
                                compact: true
                                onClicked: { root.selectedEventId = modelData.id; root.side = "after" }
                            }
                        }
                        Text {
                            visible: !!root.selectedNode
                            Layout.fillWidth: true
                            text: root.selectedNode ? (root.selectedNode.kind || "对象") + " · 此位置关联 "
                                  + root.activeEdges.filter(relation => (relation.fromType + ":" + relation.from === root.selectedNodeKey)
                                      || (relation.toType + ":" + relation.to === root.selectedNodeKey)).length + " 条" : ""
                            color: Appearance.muted; font.pixelSize: 11; wrapMode: Text.Wrap
                        }
                        QButton {
                            visible: !!root.selectedNode
                            text: root.selectedNode && root.selectedNode.type === "character" ? "打开人物卡" : "打开世界设定"
                            compact: true
                            onClicked: {
                                if (!root.selectedNode) return
                                if (root.selectedNode.type === "character") root.characterRequested(root.selectedNode.id)
                                else root.loreRequested(root.selectedNode.id)
                            }
                        }
                        GridLayout {
                            visible: !!root.selectedRelation
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 8
                            QField {
                                Layout.fillWidth: true; dense: true; fieldHeight: 34
                                label: "关系类型"; value: root.selectedRelation ? root.selectedRelation.label || "" : ""
                                onEdited: if (root.selectedRelation) AppController.updateRelationField(root.selectedRelation.id, "label", text)
                            }
                            QComboBox {
                                Layout.fillWidth: true
                                model: ["双向", "起点指向终点"]
                                currentIndex: root.selectedRelation && root.selectedRelation.direction === "forward" ? 1 : 0
                                onActivated: if (root.selectedRelation)
                                    AppController.updateRelationField(root.selectedRelation.id, "direction", currentIndex === 1 ? "forward" : "both")
                            }
                            QField {
                                Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; multiline: true; fieldHeight: 58
                                label: "关系背景"; value: root.selectedRelation ? root.selectedRelation.note || "" : ""
                                onEdited: if (root.selectedRelation) AppController.updateRelationField(root.selectedRelation.id, "note", text)
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 430
                    Layout.alignment: Qt.AlignTop
                    implicitHeight: createContents.implicitHeight + 26
                    radius: 7
                    color: "#28343b"
                    border.color: "#43565b"
                    ColumnLayout {
                        id: createContents
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 13
                        spacing: 9
                        QButton {
                            text: (root.createOpen ? "▾" : "▸") + " 建立关系类型"
                            compact: true
                            onClicked: root.createOpen = !root.createOpen
                        }
                        Text {
                            visible: root.createOpen
                            Layout.fillWidth: true
                            text: "创建关系类型不等于确认剧情变化；起点不存在的关系需在变化记录中建立。"
                            color: Appearance.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                        }
                        RowLayout {
                            visible: root.createOpen
                            Layout.fillWidth: true
                            QComboBox { id: fromPicker; Layout.fillWidth: true; model: root.nodes; textRole: "title"; valueRole: "key" }
                            Text { text: "→"; color: Appearance.dim }
                            QComboBox { id: toPicker; Layout.fillWidth: true; model: root.nodes; textRole: "title"; valueRole: "key" }
                        }
                        QComboBox {
                            id: directionPicker
                            visible: root.createOpen
                            Layout.fillWidth: true
                            model: ["双向", "起点指向终点"]
                        }
                        QTextField {
                            id: relationLabel
                            visible: root.createOpen
                            Layout.fillWidth: true
                            placeholderText: "关系类型名称"
                        }
                        QTextField {
                            id: relationNote
                            visible: root.createOpen
                            Layout.fillWidth: true
                            placeholderText: "关系背景说明"
                        }
                        QCheckBox { id: initiallyActive; visible: root.createOpen; text: "故事起点已存在" }
                        QButton {
                            visible: root.createOpen
                            text: "创建关系类型"; primary: true; compact: true
                            onClicked: {
                                const from = root.nodes[fromPicker.currentIndex]
                                const to = root.nodes[toPicker.currentIndex]
                                if (!from || !to) return
                                const id = AppController.createRelationType({
                                    from: from.id, fromType: from.type, to: to.id, toType: to.type,
                                    label: relationLabel.text, note: relationNote.text,
                                    direction: directionPicker.currentIndex === 0 ? "both" : "forward",
                                    initialActive: initiallyActive.checked
                                })
                                if (id) {
                                    root.selectRelation(id)
                                    relationLabel.clear()
                                    relationNote.clear()
                                    root.createOpen = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
