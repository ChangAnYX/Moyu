import QtQuick
import QtQuick.Controls

Item {
    id: root
    required property var editor
    readonly property var revision: editor.revision
    readonly property bool active: editor.revisionVisible && !!revision
    readonly property var changes: active ? revision.changes : []
    property var keys: []

    function sync() {
        const next = []
        for (let i = 0; i < cards.count; ++i) {
            const card = cards.itemAt(i)
            if (!card) continue
            next.push(card.key)
            editor.reserve(card.key, Math.min(editor.document.markdown.length,card.change.start),card.height + 8)
        }
        if (progress.visible) {
            next.push("revision:progress")
            editor.reserve("revision:progress",revision.start,progress.height+8)
        }
        for (const key of keys)
            if (!next.includes(key)) editor.reserve(key,0,0)
        keys = next
    }
    onChangesChanged: Qt.callLater(sync)
    Component.onCompleted: Qt.callLater(sync)

    Repeater {
        model: root.revision && !root.revision.stale ? root.changes : []
        delegate: RevisionInlineMark {
            required property var modelData
            editor: root.editor
            sourceStart: modelData.start
            sourceLength: modelData.end-modelData.start
            layoutSerial: root.editor.layoutSerial
        }
    }

    Repeater {
        id: cards
        model: root.changes
        delegate: Rectangle {
            id: card
            required property var modelData
            required property int index
            readonly property var change: modelData
            readonly property string key: "revision:" + change.id
            readonly property bool moving: change.action === "move"
            objectName: key
            y: { const serial = root.editor.layoutSerial; return root.editor.slotY(key)+4 }
            width: Math.max(0,root.width-28)
            height: body.implicitHeight + 16
            onHeightChanged: Qt.callLater(root.sync)
            radius: 6
            color: "#F7F9F7"
            border.color: root.revision.stale ? "#A44731" : "#D9E3DE"
            z: 2

            Column {
                id: body
                x: 10; y: 8
                width: Math.max(0,card.width-20)
                spacing: 4
                Flow {
                    width: parent.width
                    spacing: 5
                    Label {
                        height: accept.height
                        verticalAlignment: Text.AlignVCenter
                        text: root.revision.stale ? qsTr("候选已过期") : card.moving ? qsTr("场景移动")
                              : ({"section":qsTr("结构"),"heading":qsTr("标题"),"code":qsTr("代码块"),
                                  "listItem":qsTr("列表")}[card.change.kind] || qsTr("正文"))
                                + " · " + ({"insert":qsTr("新增"),"delete":qsTr("删除"),"replace":qsTr("修改")}[card.change.action] || "")
                        color: root.revision.stale ? "#A44731" : "#225C50"
                        font.bold: true
                    }
                    Button {
                        id: accept
                        objectName: "accept:"+card.change.id
                        text: qsTr("接受")
                        enabled: !root.revision.stale
                        onClicked: root.revision.acceptChange(card.change.id)
                    }
                    ToolButton { text: qsTr("拒绝"); onClicked: root.revision.rejectChange(card.change.id) }
                    ToolButton {
                        visible: !card.index && cards.count > 1
                        text: qsTr("全部接受")
                        enabled: !root.revision.stale
                        onClicked: root.revision.acceptAll()
                    }
                    ToolButton {
                        visible: !card.index && cards.count > 1
                        text: qsTr("全部拒绝")
                        onClicked: root.revision.rejectAll()
                    }
                    ToolButton {
                        visible: !card.index && root.revision.wholeCandidate && !card.moving && !!root.revision.proposedMarkdown
                        text: qsTr("插入下方")
                        onClicked: root.revision.insertBelow()
                    }
                    ToolButton {
                        visible: !card.index && root.revision.wholeCandidate && !card.moving && root.revision.mode !== "insert"
                        text: qsTr("替换原文")
                        onClicked: root.revision.replaceOriginal()
                    }
                }
                Label {
                    visible: card.moving
                    width: parent.width
                    textFormat: Text.PlainText
                    text: card.moving ? qsTr("移动「%1」到「%2」%3").arg(card.change.title).arg(card.change.targetTitle)
                          .arg(card.change.earlier ? qsTr("之前") : qsTr("之后")) : ""
                    wrapMode: Text.Wrap
                }
                Label {
                    visible: !card.moving && !!card.change.before
                    width: parent.width
                    textFormat: Text.PlainText
                    text: "− " + card.change.before
                    font.strikeout: true
                    color: "#8B4338"
                    wrapMode: Text.Wrap
                }
                Label {
                    visible: !card.moving && !!card.change.after
                    width: parent.width
                    textFormat: Text.PlainText
                    text: "＋ " + card.change.after
                    background: Rectangle { color: "#DFF2E8" }
                    color: "#225C50"
                    wrapMode: Text.Wrap
                }
            }
        }
    }
    Rectangle {
        id: progress
        objectName: "revisionProgress"
        visible: root.active && root.revision.running
        onVisibleChanged: Qt.callLater(root.sync)
        onHeightChanged: Qt.callLater(root.sync)
        y: { const serial = root.editor.layoutSerial; return root.editor.slotY("revision:progress")+4 }
        width: Math.max(0,root.width-28)
        height: Math.max(44,preview.implicitHeight+16)
        radius: 6
        color: "#EEF5F0"
        Label {
            id: preview
            x: 10; y: 8
            width: Math.max(0,parent.width-cancel.width-20)
            text: root.revision.proposedMarkdown.slice(-500) || qsTr("生成中…")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
        }
        Button {
            id: cancel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("取消")
            onClicked: root.revision.rejectAll()
        }
    }
}
