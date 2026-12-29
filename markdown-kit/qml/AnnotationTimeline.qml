import QtQuick
import QtQuick.Controls

Item {
    id: root
    property var thread: null
    property bool compact: false
    signal activated()

    implicitHeight: compact ? 62 : 122

    Column {
        anchors.fill: parent
        anchors.margins: 8
        spacing: compact ? 2 : 5
        Row {
            width: parent.width
            spacing: 6
            Label { text: root.thread && root.thread.resolved ? qsTr("已解决") : qsTr("批注时间线"); color: "#225C50"; font.bold: true }
            Item { width: Math.max(0, parent.width - 105); height: 1 }
            Label { text: root.thread && root.thread.entries ? qsTr("%1 条").arg(root.thread.entries.length) : qsTr("0 条"); color: "#697A73" }
        }
        Label {
            width: parent.width
            visible: !!root.thread
            text: root.thread && root.thread.entries && root.thread.entries.length
                  ? ((root.thread.entries[root.thread.entries.length - 1].author || qsTr("匿名")) + qsTr("：") +
                     (root.thread.entries[root.thread.entries.length - 1].content || ""))
                  : qsTr("尚无批注内容")
            color: "#243632"
            wrapMode: Text.Wrap
            maximumLineCount: root.compact ? 1 : 3
            elide: Text.ElideRight
        }
    }
    TapHandler { onTapped: root.activated() }
}
