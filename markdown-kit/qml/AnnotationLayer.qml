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
    readonly property var _threads: editor.annotations ? editor.annotations.threads : []
    readonly property var _activeThread: _findThread(activeThreadId)
    signal composerRequested(int start, int end)

    function _findThread(id) {
        if (!id) return null
        const list = editor.annotations ? editor.annotations.threads : []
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
        draftVisible = true
        composerRequested(first, last)
        return "pending"
    }

    function openThread(id) {
        const thread = _findThread(id)
        if (!thread || _mode(thread) === "hidden") return false
        activeThreadId = String(id)
        return true
    }

    function _mode(thread) {
        return editor.annotationMode === "default" ? (thread.mode || "popup") : editor.annotationMode
    }

    function _reserve(thread) {
        const mode = _mode(thread)
        if (mode !== "summary" && mode !== "timeline") {
            editor.reserve("annotation:" + thread.id, thread.start, 0)
            return
        }
        // 每个线程独立预留正文下方空间。
        editor.reserve("annotation:" + thread.id, thread.start, mode === "summary" ? 62 : 122)
    }

    function _syncReservations() {
        const next = []
        for (let i = 0; i < _threads.length; ++i) {
            const key = "annotation:" + _threads[i].id
            next.push(key)
            _reserve(_threads[i])
        }
        for (let i = 0; i < _reservedKeys.length; ++i)
            if (next.indexOf(_reservedKeys[i]) < 0) editor.reserve(_reservedKeys[i], 0, 0)
        _reservedKeys = next
    }

    Component.onCompleted: {
        _syncReservations()
    }
    Connections {
        target: root.editor.annotations
        ignoreUnknownSignals: true
        function onThreadsChanged() {
            root._syncReservations()
        }
    }

    Repeater {
        model: root._threads
        delegate: Item {
            id: marker
            required property var modelData
            readonly property var thread: modelData
            readonly property string mode: root._mode(thread)
            readonly property rect sourceRect: {
                const serial = root._layoutSerial
                return root.editor.rectAt(thread.start)
            }
            readonly property real reservedY: {
                const serial = root._layoutSerial
                return root.editor.slotY("annotation:" + thread.id)
            }
            visible: root.editor.annotationMode !== "hidden" && mode !== "hidden"
            x: mode === "summary" || mode === "timeline" ? 0 : Math.max(0, sourceRect.x - 7)
            y: mode === "summary" || mode === "timeline" ? reservedY : sourceRect.y
            width: mode === "summary" || mode === "timeline" ? Math.max(0, root.width - 28) : 18
            height: mode === "summary" || mode === "timeline" ? (mode === "summary" ? 62 : 122) : 20
            z: 4

            Rectangle {
                anchors.fill: parent
                radius: marker.mode === "summary" || marker.mode === "timeline" ? 7 : width / 2
                color: marker.mode === "summary" || marker.mode === "timeline" ? "#F5F8F5" : "#A44731"
                border.color: marker.thread.orphan ? "#A44731" : "#D9E3DE"
                border.width: marker.thread.orphan ? 1.5 : 1
            }

            Label {
                anchors.centerIn: parent
                visible: marker.mode !== "summary" && marker.mode !== "timeline"
                text: marker.thread.resolved ? "✓" : "•"
                color: "white"
                font.pixelSize: 13
            }

            AnnotationTimeline {
                anchors.fill: parent
                visible: marker.mode === "timeline" || marker.mode === "summary"
                compact: marker.mode === "summary"
                thread: marker.thread
                onActivated: root.openThread(marker.thread.id)
            }

            TapHandler {
                enabled: marker.mode !== "summary" && marker.mode !== "timeline"
                onTapped: root.openThread(marker.thread.id)
            }
        }
    }

    Rectangle {
        id: popup
        readonly property var thread: root._activeThread
        readonly property rect anchorRect: {
            const serial = root._layoutSerial
            return thread ? root.editor.rectAt(thread.start) : Qt.rect(0, 0, 0, 0)
        }
        visible: !!thread && root.editor.annotationMode !== "hidden"
        x: Math.max(8, Math.min(root.width - width - 30, anchorRect.x + 18))
        y: Math.max(4, Math.min(root.height - height - 4, anchorRect.y + anchorRect.height + 6))
        width: Math.min(320, Math.max(230, root.width - 40))
        height: Math.min(330, popupColumn.implicitHeight + 24)
        z: 20
        radius: 9
        color: "#FCFDFB"
        border.color: "#D9E3DE"
        border.width: 1

        Column {
            id: popupColumn
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            Row {
                width: parent.width
                spacing: 8
                Label { text: popup.thread ? (popup.thread.resolved ? qsTr("已解决") : qsTr("批注")) : ""; color: "#225C50"; font.bold: true }
                Item { width: Math.max(0, parent.width - 90); height: 1 }
                ToolButton { text: "×"; onClicked: root.activeThreadId = "" }
            }
            Label {
                width: parent.width
                visible: popup.thread && !!popup.thread.quote
                text: popup.thread ? "“" + popup.thread.quote + "”" : ""
                wrapMode: Text.Wrap
                color: "#52635D"
                maximumLineCount: 3
                elide: Text.ElideRight
            }
            ListView {
                id: entryList
                width: parent.width
                height: Math.min(180, contentHeight)
                clip: true
                spacing: 8
                model: popup.thread ? popup.thread.entries : []
                delegate: Column {
                    required property var modelData
                    width: entryList.width
                    spacing: 2
                    Label { text: modelData.author || qsTr("匿名"); color: "#225C50"; font.bold: true }
                    Label { width: parent.width; text: modelData.content || ""; wrapMode: Text.Wrap; color: "#243632" }
                }
            }
            TextArea {
                id: replyText
                width: parent.width
                height: 62
                placeholderText: qsTr("写回复…")
                wrapMode: TextEdit.Wrap
            }
            Button {
                text: qsTr("回复")
                enabled: popup.thread && replyText.text.trim().length > 0
                onClicked: {
                    root.editor.annotations.reply(popup.thread.id, replyText.text.trim(), root.editor.author)
                    replyText.clear()
                }
            }
            Label {
                visible: popup.thread && popup.thread.orphan
                text: qsTr("原文位置已失联，可重新选中原句定位。")
                color: "#A44731"
                wrapMode: Text.Wrap
            }
            Button {
                visible: popup.thread && popup.thread.orphan
                text: qsTr("用当前选区重新锚定")
                enabled: root.editor.selectionEnd > root.editor.selectionStart
                onClicked: {
                    root.editor.annotations.reanchor(popup.thread.id,
                                                     root.editor.selectionStart,
                                                     root.editor.selectionEnd)
                    root.editor.scrollToPosition(root.editor.selectionStart)
                }
            }
            Row {
                spacing: 6
                Button {
                    text: popup.thread && popup.thread.resolved ? qsTr("重新打开") : qsTr("解决")
                    onClicked: if (popup.thread) root.editor.annotations.resolve(popup.thread.id, !popup.thread.resolved)
                }
                Button {
                    text: qsTr("定位正文")
                    onClicked: if (popup.thread) root.editor.scrollToPosition(popup.thread.start)
                }
            }
        }
    }

    Rectangle {
        id: composer
        visible: root.draftVisible
        x: Math.max(8, Math.min(root.width - width - 30, draftAnchor.x + 18))
        y: Math.max(4, Math.min(root.height - height - 4, draftAnchor.y + draftAnchor.height + 6))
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
            Label { text: root.draftStart === root.draftEnd ? qsTr("给当前位置添加批注") : qsTr("批注所选内容"); color: "#225C50"; font.bold: true }
            TextArea {
                id: draftText
                width: parent.width
                height: 86
                placeholderText: qsTr("写下批注…")
                wrapMode: TextEdit.Wrap
            }
            Row {
                spacing: 8
                Button {
                    text: qsTr("添加批注")
                    enabled: draftText.text.trim().length > 0
                    onClicked: {
                        const id = root.editor.annotations.add(root.draftStart, root.draftEnd,
                                                               draftText.text.trim(), root.editor.author)
                        root.draftVisible = false
                        draftText.clear()
                        if (id !== undefined && id !== null) root.openThread(id)
                    }
                }
                Button { text: qsTr("取消"); onClicked: root.draftVisible = false }
            }
        }
    }
}
