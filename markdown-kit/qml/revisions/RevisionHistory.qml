import QtQuick
import QtQuick.Controls

Dialog {
    id: root
    required property var revision
    title: qsTr("修订历史")
    modal: true
    standardButtons: Dialog.Close
    contentItem: ListView {
        clip: true
        model: root.revision.history
        spacing: 12
        ScrollBar.vertical: ScrollBar {}
        Label { anchors.centerIn: parent; visible: !parent.count; text: qsTr("暂无修订记录") }
        delegate: Column {
            id: event
            required property var modelData
            width: ListView.view.width-16
            spacing: 4
            Label {
                font.bold: true
                color: "#225C50"
                text: ({"accepted":qsTr("已接受"),"rejected":qsTr("已拒绝"),"inserted":qsTr("插入下方"),
                        "replaced":qsTr("替换原文")}[event.modelData.status]) + " · R" + event.modelData.baseRevision
                        + " · " + Qt.formatDateTime(new Date(event.modelData.time),"yyyy-MM-dd hh:mm:ss")
            }
            Label {
                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: event.modelData.action === "move"
                    ? qsTr("移动「%1」至「%2」%3").arg(event.modelData.title).arg(event.modelData.targetTitle)
                      .arg(event.modelData.earlier ? qsTr("之前") : qsTr("之后"))
                    : [event.modelData.before ? "− " + event.modelData.before : "",
                       event.modelData.after ? "＋ " + event.modelData.after : ""].filter(Boolean).join("\n")
            }
        }
    }
}
