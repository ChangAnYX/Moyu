import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

FocusScope {
    id: bar
    required property var editor
    property bool replacing: false
    property int matches: 0
    property alias query: field.text
    signal closed()
    visible: false
    height: visible ? form.implicitHeight + 12 : 0
    function open(replaceMode, selected) {
        replacing = replaceMode
        visible = true
        if (selected && !selected.includes("\n")) query = selected
        refresh()
        field.forceActiveFocus()
        field.selectAll()
    }
    function refresh() {
        matches = editor.document.setSearch(visible ? query : "")
    }
    function dismiss() {
        visible = false
        refresh()
        closed()
    }
    Keys.onEscapePressed: dismiss()
    Rectangle { anchors.fill: parent; color: "#F1F6F3" }
    ColumnLayout {
        id: form
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: field
                objectName: "markdownQuery"
                Layout.fillWidth: true
                Layout.minimumWidth: 45
                placeholderText: qsTr("查找")
                onTextChanged: if (bar.visible) bar.refresh()
                onAccepted: bar.editor.findNext(text)
                Keys.onReturnPressed: event => {
                    if (inputMethodComposing) { event.accepted = false; return }
                    if (event.modifiers & Qt.ShiftModifier) bar.editor.findPrevious(text)
                    else bar.editor.findNext(text)
                }
            }
            Label { text: bar.matches; color: "#56736B"; visible: field.text.length > 0 }
            ToolButton {
                text: "↑"
                enabled: bar.matches > 0
                ToolTip.visible: hovered
                ToolTip.text: qsTr("上一个")
                onClicked: bar.editor.findPrevious(field.text)
            }
            ToolButton {
                text: "↓"
                enabled: bar.matches > 0
                ToolTip.visible: hovered
                ToolTip.text: qsTr("下一个")
                onClicked: bar.editor.findNext(field.text)
            }
            ToolButton {
                text: qsTr("替换")
                checkable: true
                checked: bar.replacing
                onClicked: bar.replacing = !bar.replacing
            }
            ToolButton {
                text: "×"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("关闭")
                onClicked: bar.dismiss()
            }
        }
        RowLayout {
            visible: bar.replacing
            Layout.fillWidth: true
            TextField {
                id: replacement
                objectName: "markdownReplacement"
                Layout.fillWidth: true
                Layout.minimumWidth: 45
                placeholderText: qsTr("替换为")
                onAccepted: bar.editor.replaceNext(field.text,text)
            }
            Button {
                text: qsTr("替换")
                enabled: bar.matches > 0
                onClicked: bar.editor.replaceNext(field.text,replacement.text)
            }
            Button {
                objectName: "markdownReplaceAll"
                text: qsTr("全部替换")
                enabled: bar.matches > 0
                onClicked: bar.editor.replaceAll(field.text,replacement.text)
            }
        }
    }
}
