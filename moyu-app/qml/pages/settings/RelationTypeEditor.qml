import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import DesignKit as DK

Rectangle {
    id: root
    enum View { Collapsed, Expanded }
    property var nodes: []
    property int viewIndex: RelationTypeEditor.Collapsed
    signal toggleRequested()
    signal createRequested(var draft)
    function resetForm() { relationLabel.clear(); relationNote.clear() }

        Layout.fillWidth: true
        Layout.preferredWidth: 430
        Layout.alignment: Qt.AlignTop
        implicitHeight: createContents.implicitHeight + 26
        radius: 7
        color: "#28343b"
        border.color: "#43565b"
        ColumnLayout {
            id: createContents
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 13
            spacing: 9
            DK.Button {
                iconName: root.viewIndex === RelationTypeEditor.Expanded ? "chevronDown" : "chevronRight"
                text: qsTr("建立关系类型")
                compact: true
                onClicked: root.toggleRequested()
            }
            Text {
                visible: root.viewIndex === RelationTypeEditor.Expanded
                Layout.fillWidth: true
                text: qsTr("创建关系类型不等于确认剧情变化；起点不存在的关系需在变化记录中建立。")
                color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
            }
            RowLayout {
                visible: root.viewIndex === RelationTypeEditor.Expanded
                Layout.fillWidth: true
                DK.ComboBox { id: fromPicker; Layout.fillWidth: true; model: root.nodes; textRole: "title"; valueRole: "key" }
                DK.Icon { name: "chevronRight"; color: DK.Theme.dim; size: 12 }
                DK.ComboBox { id: toPicker; Layout.fillWidth: true; model: root.nodes; textRole: "title"; valueRole: "key" }
            }
            DK.ComboBox {
                id: directionPicker
                visible: root.viewIndex === RelationTypeEditor.Expanded
                Layout.fillWidth: true
                model: [qsTr("双向"), qsTr("起点指向终点")]
            }
            QQC.TextField {
                id: relationLabel
                visible: root.viewIndex === RelationTypeEditor.Expanded
                Layout.fillWidth: true
                placeholderText: qsTr("关系类型名称")
            }
            QQC.TextField {
                id: relationNote
                visible: root.viewIndex === RelationTypeEditor.Expanded
                Layout.fillWidth: true
                placeholderText: qsTr("关系背景说明")
            }
            DK.CheckBox { id: initiallyActive; visible: root.viewIndex === RelationTypeEditor.Expanded; text: qsTr("故事起点已存在") }
            DK.Button {
                visible: root.viewIndex === RelationTypeEditor.Expanded
                text: qsTr("创建关系类型"); primary: true; compact: true
            onClicked: {
                const from = root.nodes[fromPicker.currentIndex]
                const to = root.nodes[toPicker.currentIndex]
                if (!from || !to) return
                root.createRequested({
                    from: from.id, fromType: from.type, to: to.id, toType: to.type,
                    label: relationLabel.text, note: relationNote.text,
                    direction: directionPicker.currentIndex === 0 ? "both" : "forward",
                    initialActive: initiallyActive.checked
                })
            }
            }
        }
    }
