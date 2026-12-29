import QtQuick
import QtQuick.Controls

// 修订标记和候选卡片使用正文坐标。
Item {
    id: root
    required property var editor
    property int _layoutSerial: editor.layoutSerial
    readonly property var _changes: editor.revision ? editor.revision.changes : []
    readonly property bool stale: !!(editor.revision && editor.revision.stale)
    readonly property bool visibleRevision: editor.revisionVisible && !!editor.revision
    property int _changeCount: _changes.length

    function _reserve(change) {
        editor.reserve("revision:" + change.id, change.start, root.visibleRevision ? 94 : 0)
    }
    property var _reservedKeys: []
    property int _revisionPulse: editor.revision ? editor.revision.running : 0
    function _syncReservations() {
        const next = []
        for (let i = 0; i < _changes.length; ++i) {
            const key = "revision:" + _changes[i].id
            next.push(key)
            _reserve(_changes[i])
        }
        for (let i = 0; i < _reservedKeys.length; ++i)
            if (next.indexOf(_reservedKeys[i]) < 0) editor.reserve(_reservedKeys[i], 0, 0)
        _reservedKeys = next
    }
    Component.onCompleted: _syncReservations()
    onChangeCountChanged: _syncReservations()
    onVisibleRevisionChanged: _syncReservations()
    Connections {
        target: root.editor.revision
        ignoreUnknownSignals: true
        function onChangesChanged() { root._syncReservations() }
    }

    Repeater {
        model: root._changes
        delegate: Item {
            id: changeItem
            required property var modelData
            readonly property var change: modelData
            readonly property real slotY: {
                const serial = root._layoutSerial
                return root.editor.slotY("revision:" + change.id)
            }
            visible: root.visibleRevision
            x: 0
            y: slotY
            width: Math.max(0, root.width - 28)
            height: 94

            Repeater {
                model: changeItem.change.inlineSpans || []
                delegate: RevisionInlineMark {
                    z: 2
                    required property var modelData
                    editor: root.editor
                    sourceStart: changeItem.change.start + (modelData.beforeStart || 0)
                    sourceLength: modelData.beforeLength || 0
                    layoutSerial: root._layoutSerial
                    beforeText: modelData.before || ""
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 8
                color: "#F7F9F7"
                border.color: root.stale ? "#A44731" : "#D9E3DE"
                border.width: root.stale ? 1.5 : 1
            }
            Column {
                anchors.fill: parent
                anchors.margins: 9
                spacing: 3
                Row {
                    width: parent.width
                    spacing: 6
                    Label { text: root.stale ? qsTr("候选已过期") : qsTr("修改建议"); color: root.stale ? "#A44731" : "#225C50"; font.bold: true }
                    Item { width: Math.max(0, parent.width - 170); height: 1 }
                    Button { text: qsTr("接受"); enabled: !root.stale && !root.editor.revision.running; onClicked: root.editor.revision.acceptChange(changeItem.change.id) }
                    Button { text: qsTr("拒绝"); enabled: !root.stale && !root.editor.revision.running; onClicked: root.editor.revision.rejectChange(changeItem.change.id) }
                }
                Label {
                    width: parent.width
                    text: changeItem.change.before ? "− " + changeItem.change.before : qsTr("＋ 新增内容")
                    color: "#8B4338"
                    wrapMode: Text.Wrap
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    text: changeItem.change.after ? "＋ " + changeItem.change.after : qsTr("− 删除内容")
                    color: "#225C50"
                    wrapMode: Text.Wrap
                    maximumLineCount: 1
                    elide: Text.ElideRight
                }
            }
        }
    }

    Rectangle {
        readonly property rect anchorRect: {
            const serial = root._layoutSerial
            return root.editor.rectAt(root.editor.proposalPosition)
        }
        visible: root.visibleRevision && !!root.editor.revision.running
        x: 0
        y: anchorRect.y + anchorRect.height + 4
        width: Math.max(0, root.width - 28)
        height: 34
        radius: 6
        color: "#EEF5F0"
        border.color: "#B8D1C3"
        Label { anchors.centerIn: parent; text: qsTr("正在生成候选修订…"); color: "#225C50" }
    }

    Row {
        visible: root.visibleRevision && root._changes.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.top: parent.top
        spacing: 4
        z: 8
        Button { text: qsTr("全部接受"); enabled: !root.stale && !root.editor.revision.running; onClicked: root.editor.revision.acceptAll() }
        Button { text: qsTr("全部拒绝"); enabled: !root.stale && !root.editor.revision.running; onClicked: root.editor.revision.rejectAll() }
    }
}
