import QtQuick
import QtQuick.Layouts
import DesignKit as DK

Rectangle {
    id: root
    property var nodes: []
    property var activeEdges: []
    property string selectedNodeKey: ""
    property string selectedRelationId: ""
    signal nodeSelected(string key)
    signal relationSelected(string id)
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
    function nodeColor(node, index) {
        if (node.type === "character") return [AppTheme.dataBlue, AppTheme.dataTeal, AppTheme.secondaryAccent, AppTheme.dataRose, AppTheme.accent][index % 5]
        return [AppTheme.dataOrange, AppTheme.dataRose, AppTheme.dataGreen, AppTheme.dataOrange][nodes.slice(0, index).filter(item => item.type === "lore").length % 4]
    }
    onEdgeSegmentsChanged: linkCanvas.requestPaint()
    onSelectedRelationIdChanged: linkCanvas.requestPaint()
    Connections {
        target: AppTheme
        function onConfigChanged() { linkCanvas.requestPaint() }
    }

    Layout.fillWidth: true
    Layout.preferredHeight: root.graphHeight
    radius: AppTheme.panelRadius
    color: AppTheme.surfaceContainer
    border.color: AppTheme.outline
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
                    ctx.fillStyle = AppTheme.outlineVariant
                    for (let x = 0; x < width; x += 24)
                        for (let y = 0; y < height; y += 24)
                            ctx.fillRect(x, y, 1, 1)
                    for (const segment of root.edgeSegments) {
                        ctx.beginPath()
                        ctx.moveTo(segment.fromX, segment.fromY)
                        ctx.lineTo(segment.toX, segment.toY)
                        ctx.strokeStyle = segment.id === root.selectedRelationId ? AppTheme.warning : AppTheme.textTertiary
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
                        if (nearest) root.relationSelected(nearest)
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
                    radius: AppTheme.overlayRadius
                    color: root.selectedRelationId === modelData.id ? AppTheme.warningContainer : AppTheme.dataTealContainer
                    border.color: root.selectedRelationId === modelData.id ? AppTheme.warning : AppTheme.outline
                    Text {
                        id: labelText
                        anchors.centerIn: parent
                        text: edgeLabel.modelData.label.length > 8 ? edgeLabel.modelData.label.slice(0, 7) + "…" : edgeLabel.modelData.label
                        color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.relationSelected(edgeLabel.modelData.id) }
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
                        width: 98; height: 98; radius: height / 2
                        color: "transparent"
                        border.width: 3
                        border.color: root.selectedNodeKey === graphNode.modelData.key ? AppTheme.warning : "transparent"
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 13
                        width: 72; height: 72; radius: height / 2
                        color: root.nodeColor(graphNode.modelData, graphNode.index)
                        border.width: 2
                        border.color: graphNode.modelData.type === "lore" ? AppTheme.warning : AppTheme.dataTeal
                        Text {
                            anchors.centerIn: parent
                            visible: graphNode.modelData.type !== "lore"
                            text: String(graphNode.modelData.title || "?").slice(0, 1)
                            color: AppTheme.textOnColor; font.pixelSize: AppTheme.scaledFont(27); font.bold: true
                        }
                        DK.Icon {
                            anchors.centerIn: parent
                            visible: graphNode.modelData.type === "lore"
                            name: "globe"
                            color: AppTheme.textOnColor
                            size: AppTheme.iconSizeLg
                        }
                    }
                    Rectangle {
                        x: 0; y: 91
                        width: 132; height: 28; radius: AppTheme.panelRadius
                        color: root.selectedNodeKey === graphNode.modelData.key ? AppTheme.warningContainer : AppTheme.surfaceContainer
                        border.color: root.selectedNodeKey === graphNode.modelData.key ? AppTheme.warning : AppTheme.textTertiary
                        Text {
                            anchors.centerIn: parent
                            text: graphNode.modelData.title || "对象"
                            color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true
                            elide: Text.ElideRight
                            width: parent.width - 10
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                    Text {
                        x: 0; y: 123
                        width: 132
                        text: graphNode.modelData.kind || (graphNode.modelData.type === "lore" ? "世界设定" : "人物")
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.nodeSelected(graphNode.modelData.key) }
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
        radius: AppTheme.controlRadius
        color: AppTheme.surfaceContainer
        border.color: AppTheme.outline
        Text {
            id: noLinks
            anchors.centerIn: parent
            text: qsTr("此位置还没有已建立的关系。人物和设定仍可作为节点查看。")
            color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption
        }
    }
}
