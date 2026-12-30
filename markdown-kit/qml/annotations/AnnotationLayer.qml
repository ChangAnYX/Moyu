import QtQuick
import QtQuick.Controls

// 批注角标、时间线和浮窗与正文坐标同步。
Item {
    id: root
    required property var editor

    // 当前打开的批注线程。
    property string activeThreadId: ""
    property int draftStart: -1
    property int draftEnd: -1
    property bool draftVisible: false
    property var _reservedKeys: []
    property int _layoutSerial: editor.layoutSerial
    property int draftRevision: -1
    readonly property var _threads: editor.annotations
        ? editor.annotations.threads.filter(t => t.documentId === editor.document.documentId) : []
    readonly property var pending: _threads.filter(t => t.orphan && _mode(t) !== "hidden")
    on_ThreadsChanged: Qt.callLater(_syncReservations)
    required property real viewportTop
    required property real viewportHeight
    signal composerRequested(int start, int end)

    function _findThread(id) {
        if (!id) return null
        const list = _threads
        for (let i = 0; i < list.length; ++i)
            if (String(list[i].id) === String(id)) return list[i]
        return null
    }

    function request(start, end) {
        if (!editor.annotations) return ""
        const first = Math.max(0, Math.min(start, end))
        const last = Math.max(first, Math.max(start, end))
        draftStart = first
        draftEnd = last
        draftRevision = editor.document.revision
        activeThreadId = ""
        draftVisible = true
        draftText.forceActiveFocus()
        composerRequested(first, last)
        return "pending"
    }

    function cancelDraft() {
        draftVisible = false
        draftText.clear()
        editor.focusEditor()
    }
    function openThread(id) {
        const thread = _findThread(id)
        if (!thread || _mode(thread) === "hidden") return false
        if (!thread.orphan && _mode(thread) === "summary") {
            activeThreadId = ""
            editor.scrollToPosition(thread.start)
        } else if (thread.orphan || _mode(thread) === "popup") activeThreadId = id
        else return false
        return true
    }

    function _mode(thread) {
        const mode = editor.annotationMode === "default" ? thread.mode : editor.annotationMode
        return mode === "timeline" ? "summary" : (mode || "popup")
    }
    function underlines() {
        const ranges = []
        for (const t of _threads)
            if (!t.orphan && t.end > t.start && _mode(t) !== "hidden")
                ranges.push({ start: t.start, end: t.end })
        return ranges
    }
    function _syncReservations() {
        const keys = []
        for (let i = 0; i < cards.count; ++i) {
            const item = cards.itemAt(i)
            if (!item || !item.embedded) continue
            const key = "annotation:" + item.thread.id
            keys.push(key)
            editor.reserve(key, item.thread.start, Math.ceil(item.panelHeight) + 14)
        }
        for (const key of _reservedKeys)
            if (!keys.includes(key)) editor.reserve(key, 0, 0)
        _reservedKeys = keys
        const active = _findThread(activeThreadId)
        if (!active || _mode(active) === "hidden" || (!active.orphan && _mode(active) !== "popup")) activeThreadId = ""
        Qt.callLater(editor._layoutSlots)
    }
    Connections {
        target: root.editor.annotations
        function onChanged() { Qt.callLater(root._syncReservations) }
    }
    Component.onCompleted: Qt.callLater(_syncReservations)
    Connections {
        target: root.editor
        function onAnnotationModeChanged() { Qt.callLater(root._syncReservations) }
    }

    Connections {
        target: root.editor.document
        function onReset() {
            root.activeThreadId = ""
            root.draftVisible = false
            draftText.clear()
        }
    }
    Button {
        objectName: "annotationPending"
        visible: root.pending.length > 0
        text: qsTr("待定位 (%1)").arg(root.pending.length)
        anchors.right: parent.right
        y: root.viewportTop + 6
        z: 12
        focusPolicy: Qt.NoFocus
        onClicked: {
            if (!root.pending.length) return
            const index = root.pending.findIndex(t => t.id === root.activeThreadId)
            root.openThread(root.pending[(index+1) % root.pending.length].id)
        }
    }

    Repeater {
        id: cards
        model: root._threads.length
        delegate: Item {
            id: card
            required property int index
            readonly property var thread: root._threads[index] || ({id: "", entries: [], start: 0})
            readonly property string mode: root._mode(thread)
            readonly property bool embedded: !thread.orphan && mode === "summary"
            readonly property bool opened: (thread.orphan || mode === "popup") && mode !== "hidden"
                                           && root.activeThreadId === thread.id
            readonly property var peers: mode === "popup" && !thread.orphan
                ? root._threads.filter(t => !t.orphan && t.start === thread.start && root._mode(t) === "popup") : []
            readonly property real panelHeight: panel.implicitHeight
            readonly property rect sourceRect: {
                const serial = root._layoutSerial
                return thread.orphan ? Qt.rect(0,0,0,0) : root.editor.rectAt(thread.start)
            }
            width: root.width
            z: opened ? 10 : 1
            onPanelHeightChanged: Qt.callLater(root._syncReservations)
            onEmbeddedChanged: Qt.callLater(root._syncReservations)

            Rectangle {
                objectName: "annotationMarker:" + card.thread.id
                visible: !card.thread.orphan && (card.mode === "marker" ||
                         (card.peers.length > 0 && card.peers[0].id === card.thread.id))
                width: 17
                height: 17
                radius: 8.5
                color: "#225C50"
                x: Math.max(-20, card.sourceRect.x - width)
                y: card.sourceRect.y - 5
                Label {
                    anchors.centerIn: parent
                    text: card.peers.length > 1 ? card.peers.length : card.thread.resolved ? "✓" : card.index + 1
                    color: "white"
                    font.pixelSize: 11
                }
                TapHandler {
                    enabled: card.mode === "popup"
                    onTapped: {
                        const next = card.peers.findIndex(t => t.id === root.activeThreadId) + 1
                        root.activeThreadId = next < card.peers.length ? card.peers[next].id : ""
                    }
                }
            }

            AnnotationTimeline {
                id: panel
                thread: card.thread
                editor: root.editor
                embedded: card.embedded
                visible: embedded || card.opened
                width: embedded ? card.width : Math.min(340, card.width)
                height: embedded ? implicitHeight : Math.min(implicitHeight, Math.max(0, root.viewportHeight - (thread.orphan ? 54 : 24)))
                x: embedded ? 0 : thread.orphan ? card.width - width : Math.max(0, Math.min(card.width - width, card.sourceRect.x + 10))
                y: {
                    const serial = root._layoutSerial
                    if (thread.orphan) return root.viewportTop + 46
                    if (embedded) return root.editor.slotY("annotation:" + thread.id) + 7
                    return Math.max(root.viewportTop + 8, Math.min(root.viewportTop + root.viewportHeight - height - 8,
                                    card.sourceRect.y + card.sourceRect.height + 6))
                }
                onDismissed: root.activeThreadId = ""
            }
        }
    }

    Rectangle {
        id: composer
        visible: root.draftVisible
        readonly property bool stale: root.draftRevision !== root.editor.document.revision
        x: Math.max(8, Math.min(root.width - width - 30, draftAnchor.x + 18))
        y: Math.max(root.viewportTop + 6, Math.min(root.viewportTop + root.viewportHeight - height - 6, draftAnchor.y + draftAnchor.height + 6))
        width: Math.min(320, Math.max(230, root.width - 40))
        height: composerColumn.implicitHeight + 24
        z: 21
        radius: 9
        color: "#FCFDFB"
        border.color: "#B8D1C3"
        property rect draftAnchor: {
            const serial = root._layoutSerial
            return root.editor.rectAt(Math.max(0, root.draftStart))
        }
        Column {
            id: composerColumn
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            Label { text: composer.stale ? qsTr("正文已变更，请重新选择批注位置") : qsTr("添加批注"); color: "#225C50"; font.bold: true }
            TextArea {
                id: draftText
                objectName: "annotationDraft"
                Keys.onEscapePressed: root.cancelDraft()
                width: parent.width
                height: 86
                placeholderText: qsTr("写下批注…")
                wrapMode: TextEdit.Wrap
            }
            Row {
                spacing: 8
                Button {
                    text: qsTr("添加批注")
                    enabled: !composer.stale && draftText.text.trim().length > 0
                    onClicked: {
                        const id = root.editor.annotations.add(root.draftStart, root.draftEnd,
                                                               draftText.text.trim(), root.editor.author)
                        if (!id) return
                        root.cancelDraft()
                        root.openThread(id)
                    }
                }
                Button { text: qsTr("取消"); onClicked: root.cancelDraft() }
            }
        }
    }
}
