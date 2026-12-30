import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Both placements use this panel. History is local UI state, never a thread mode.
Rectangle {
    id: panel
    required property var thread
    required property var editor
    required property bool embedded
    property bool expanded: false
    property bool replying: false
    property string pendingEntry: ""
    property bool deletingThread: false
    readonly property string quote: thread.currentQuote || thread.quote || ""
    readonly property var entries: thread.entries || []
    readonly property string threadId: thread.id
    signal dismissed()

    function cancelDelete() {
        pendingEntry = ""
        deletingThread = false
    }

    objectName: "annotationPanel:" + threadId
    implicitHeight: body.implicitHeight + 20
    color: "#FCFDFB"
    radius: 8
    border.color: thread.orphan ? "#A44731" : "#B8D1C3"
    onThreadIdChanged: {
        cancelDelete()
        expanded = false
        replying = false
        replyText.clear()
    }
    onVisibleChanged: if (!visible) {
        expanded = false
        cancelDelete()
    }
    onExpandedChanged: cancelDelete()
    onEntriesChanged: cancelDelete()

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.margins: 10
        contentHeight: body.implicitHeight
        contentWidth: width
        clip: true
        interactive: !panel.embedded && contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: viewport.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        onContentHeightChanged: returnToBounds()
        Column {
            id: body
            width: viewport.width - (viewport.interactive ? 10 : 0)
            spacing: 5
            RowLayout {
                width: parent.width
                spacing: 4
                Label {
                    Layout.fillWidth: true
                    text: panel.thread.resolved ? qsTr("已解决") : qsTr("批注")
                    color: "#225C50"
                    font.bold: true
                    elide: Text.ElideRight
                }
                ToolButton {
                    objectName: "annotationHistory"
                    visible: panel.entries.length > 1
                    text: panel.expanded ? qsTr("收起历史") : qsTr("历史记录 (%1)").arg(panel.entries.length - 1)
                    onClicked: panel.expanded = !panel.expanded
                }
                ToolButton {
                    visible: !panel.embedded
                    text: "×"
                    Accessible.name: qsTr("关闭批注")
                    onClicked: panel.dismissed()
                }
            }
            Repeater {
                model: panel.expanded ? panel.entries.length : Math.min(panel.entries.length, 1)
                delegate: Column {
                    id: record
                    required property int index
                    readonly property var entry: panel.entries[panel.entries.length - 1 - index] || ({})
                    readonly property bool confirming: panel.pendingEntry !== "" && panel.pendingEntry === entry.id
                    width: body.width
                    spacing: 3
                    Rectangle { width: parent.width; height: 1; color: "#D9E3DE" }
                    RowLayout {
                        width: parent.width
                        spacing: 4
                        Label {
                            Layout.fillWidth: true
                            text: (record.entry.author || (record.entry.authorType === "system" ? qsTr("系统") : qsTr("匿名"))) + (record.entry.time
                                  ? "  ·  " + Qt.formatDateTime(new Date(record.entry.time), "yyyy-MM-dd hh:mm") : "")
                            textFormat: Text.PlainText
                            color: "#225C50"
                            elide: Text.ElideRight
                        }
                        ToolButton {
                            objectName: "annotationCancelEntry:" + record.index
                            visible: record.confirming
                            text: qsTr("取消")
                            onClicked: panel.cancelDelete()
                        }
                        ToolButton {
                            objectName: "annotationDeleteEntry:" + record.index
                            visible: panel.entries.length > 1 && !panel.deletingThread
                            text: record.confirming ? qsTr("确认删除此条") : qsTr("删除此条")
                            palette.buttonText: record.confirming ? "#A44731" : "#647770"
                            onClicked: {
                                if (!record.confirming) {
                                    panel.pendingEntry = record.entry.id
                                    return
                                }
                                panel.editor.annotations.removeEntry(panel.threadId, panel.pendingEntry)
                            }
                        }
                    }
                    Label {
                        objectName: "annotationQuote:" + record.index
                        visible: !!record.entry.quote && (record.index > 0 || panel.thread.orphan
                                                        || record.entry.quote !== panel.quote)
                        width: parent.width
                        text: qsTr("当时原文：%1").arg(parent.entry.quote || "")
                        textFormat: Text.PlainText
                        color: "#647770"
                        wrapMode: Text.Wrap
                    }
                    Label {
                        objectName: "annotationEntry"
                        width: parent.width
                        text: parent.entry.content || ""
                        textFormat: Text.PlainText
                        color: "#243632"
                        wrapMode: Text.Wrap
                    }
                }
            }
            Label {
                visible: panel.thread.orphan
                width: parent.width
                text: qsTr("原文位置已失联，请重新选中原句。")
                color: "#A44731"
                wrapMode: Text.Wrap
            }
            Button {
                visible: panel.thread.orphan
                objectName: "annotationReanchor"
                focusPolicy: Qt.NoFocus
                enabled: panel.editor.selectionEnd > panel.editor.selectionStart
                text: qsTr("用当前选区重新锚定")
                onClicked: panel.editor.annotations.reanchor(panel.threadId, panel.editor.selectionStart, panel.editor.selectionEnd)
            }
            TextArea {
                id: replyText
                visible: panel.replying
                width: parent.width
                placeholderText: qsTr("写回复…")
                wrapMode: TextEdit.Wrap
                onCursorRectangleChanged: if (activeFocus && viewport.interactive)
                    viewport.contentY = Math.max(0, y + cursorRectangle.y + cursorRectangle.height - viewport.height)
            }
            Flow {
                width: parent.width
                spacing: 5
                visible: !panel.deletingThread
                ToolButton {
                    text: panel.replying ? qsTr("发送") : qsTr("回复")
                    enabled: !panel.replying || replyText.text.trim().length > 0
                    onClicked: {
                        if (!panel.replying) {
                            panel.replying = true
                            replyText.forceActiveFocus()
                            Qt.callLater(() => viewport.contentY = Math.max(0, viewport.contentHeight - viewport.height))
                        } else if (panel.editor.annotations.reply(panel.threadId, replyText.text.trim(), panel.editor.author)) {
                            panel.replying = false
                            panel.expanded = false
                            replyText.clear()
                            viewport.contentY = 0
                        }
                    }
                }
                ToolButton {
                    visible: panel.replying
                    text: qsTr("取消")
                    onClicked: panel.replying = false
                }
                ToolButton {
                    text: panel.thread.resolved ? qsTr("重新打开") : qsTr("解决")
                    onClicked: panel.editor.annotations.resolve(panel.threadId, !panel.thread.resolved, panel.editor.author)
                }
                ToolButton {
                    visible: !panel.thread.orphan
                    text: qsTr("定位正文")
                    onClicked: {
                        panel.editor.selectRange(panel.thread.start, panel.thread.end)
                        panel.editor.scrollToPosition(panel.thread.start)
                        if (!panel.embedded) panel.dismissed()
                    }
                }
                ToolButton {
                    objectName: "annotationDeleteThread"
                    text: panel.entries.length > 1 ? qsTr("删除整组") : qsTr("删除批注")
                    palette.buttonText: "#A44731"
                    onClicked: {
                        panel.pendingEntry = ""
                        panel.deletingThread = true
                    }
                }
            }
            Flow {
                visible: panel.deletingThread
                width: parent.width
                spacing: 5
                Label {
                    text: panel.entries.length > 1 ? qsTr("删除全部 %1 条记录？").arg(panel.entries.length)
                                                   : qsTr("删除这条批注？")
                    color: "#A44731"
                    height: confirmDelete.height
                    verticalAlignment: Text.AlignVCenter
                }
                ToolButton {
                    objectName: "annotationCancelDelete"
                    text: qsTr("取消")
                    onClicked: panel.cancelDelete()
                }
                ToolButton {
                    id: confirmDelete
                    objectName: "annotationConfirmDelete"
                    text: qsTr("确认删除")
                    palette.buttonText: "#A44731"
                    onClicked: panel.editor.annotations.remove(panel.threadId)
                }
            }
        }
    }
}
