pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import DesignKit as DK

Rectangle {
    id: root
    property string toolViewId: "demo"
    property string caption: "工具内容"
    property int counter: 0
    property alias note: input.text
    property alias scrollPosition: list.contentY
    color: DK.Theme.neutralSurface
    Column {
        id: intro
        x: 12; y: 9; width: Math.max(0, parent.width - 24); spacing: 7
        Text { text: root.caption; color: DK.Theme.neutralText; font.pixelSize: 12; width: parent.width; elide: Text.ElideRight }
        QQC.TextField {
            id: input
            objectName: "input-" + root.toolViewId
            width: parent.width; height: 30
            text: ""; placeholderText: qsTr("输入内容，拖动后仍保留")
            selectByMouse: true
            color: DK.Theme.neutralText
            placeholderTextColor: DK.Theme.neutralTextDisabled
            font.pixelSize: 11
            background: Rectangle { radius: DK.Theme.controlRadius; color: DK.Theme.neutralDisabled; border.color: input.activeFocus ? DK.Theme.accentSurface : DK.Theme.neutralBorder }
        }
        Row {
            spacing: 8
            DK.Button { height: 26; text: qsTr("计数 +1"); onClicked: root.counter++ }
            Text { height: 26; text: String(root.counter); color: DK.Theme.accentSurface; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
        }
    }
    ListView {
        id: list
        x: 8; y: intro.y + intro.height + 9
        width: Math.max(0, parent.width - 16); height: Math.max(0, parent.height - y)
        clip: true
        model: 50
        QQC.ScrollBar.vertical: DK.ScrollBar {}
        delegate: Rectangle {
            required property int index
            width: list.width; height: 27
            color: index % 2 ? "transparent" : Qt.alpha(DK.Theme.neutralHover, 0.4)
            Text {
                x: 9; height: parent.height; width: parent.width - 18
                text: (index < 9 ? "0" : "") + (index + 1) + "    " + root.caption
                color: DK.Theme.neutralTextMuted; font.pixelSize: 11
                verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
            }
        }
    }
}
