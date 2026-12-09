import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    property var nodes: []
    property var activeEdges: []
    property string selectedNodeKey: ""
    property var selectedNode: null
    property var selectedRelation: null
    property var selectedState: ({})
    property var relationEvents: []
    property string sourceLabel: ""
    signal sourceRequested(string chapterId, string eventId)
    signal eventSelected(string id)
    signal nodeOpenRequested(string type, string id)
    signal relationFieldEdited(string relationId, string field, var value)

        Layout.fillWidth: true
        Layout.preferredWidth: 650
        Layout.alignment: Qt.AlignTop
        implicitHeight: inspectorContents.implicitHeight + 26
        radius: AppTheme.panelRadius
        color: AppTheme.surfaceContainer
        border.color: AppTheme.outlineVariant
        ColumnLayout {
            id: inspectorContents
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 13
            spacing: 9
            Text { text: qsTr("关系详情"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
            Text {
                text: root.selectedNode ? root.selectedNode.title : root.selectedRelation ? root.selectedRelation.label : "选择节点或连线"
                color: AppTheme.textPrimary; font.pixelSize: AppTheme.scaledFont(16); font.bold: true
            }
            Text {
                visible: !!root.selectedRelation
                Layout.fillWidth: true
                text: root.selectedRelation
                    ? (root.nodes.find(node => node.type === (root.selectedRelation.fromType || "character") && node.id === root.selectedRelation.from)?.title || "?")
                      + (root.selectedRelation.direction === "forward" ? " → " : " ↔ ")
                      + (root.nodes.find(node => node.type === (root.selectedRelation.toType || "character") && node.id === root.selectedRelation.to)?.title || "?")
                    : ""
                color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
            }
            Rectangle {
                visible: !!root.selectedRelation
                Layout.fillWidth: true
                implicitHeight: currentStatus.implicitHeight + 20
                radius: AppTheme.controlRadius
                color: AppTheme.surfaceContainer
                border.color: AppTheme.outline
                ColumnLayout {
                    id: currentStatus
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 3
                    Text { text: qsTr("此刻状态"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                    Text {
                        text: root.selectedState.active ? root.selectedState.state : root.selectedState.lastNode ? "已结束" : "尚未建立"
                        color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.selectedState.note || "尚无关系说明"
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                    }
                }
            }
            CompactButton {
                visible: !!root.selectedRelation && !!root.selectedState.lastNode
                text: qsTr("来源 · ") + root.sourceLabel
                onClicked: root.sourceRequested(root.selectedState.lastNode.chapterId, root.selectedState.lastNode.id)
            }
            Repeater {
                model: root.selectedRelation ? root.relationEvents : []
                delegate: CompactButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: qsTr("第 ") + modelData.chapterNumber + " 章 · " + modelData.title
                    onClicked: root.eventSelected(modelData.id)
                }
            }
            Text {
                visible: !!root.selectedNode
                Layout.fillWidth: true
                text: root.selectedNode ? (root.selectedNode.kind || "对象") + " · 此位置关联 "
                      + root.activeEdges.filter(relation => (relation.fromType + ":" + relation.from === root.selectedNodeKey)
                          || (relation.toType + ":" + relation.to === root.selectedNodeKey)).length + " 条" : ""
                color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
            }
            CompactButton {
                visible: !!root.selectedNode
                text: root.selectedNode && root.selectedNode.type === "character" ? "打开人物卡" : "打开世界设定"
                onClicked: if (root.selectedNode) root.nodeOpenRequested(root.selectedNode.type, root.selectedNode.id)
            }
            GridLayout {
                visible: !!root.selectedRelation
                Layout.fillWidth: true
                Layout.topMargin: AppTheme.spacingSm
                columns: 2
                columnSpacing: 8
                rowSpacing: 8
                FieldSingleLine {
                    Layout.fillWidth: true; dense: true; fieldHeight: 34
                    label: "关系类型"; value: root.selectedRelation ? root.selectedRelation.label || "" : ""
                    onEdited: text => { if (root.selectedRelation) root.relationFieldEdited(root.selectedRelation.id, "label", text) }
                }
                DK.ComboBox {
                    Layout.fillWidth: true
                    model: ["双向", "起点指向终点"]
                    currentIndex: root.selectedRelation && root.selectedRelation.direction === "forward" ? 1 : 0
                    onActivated: if (root.selectedRelation)
                        root.relationFieldEdited(root.selectedRelation.id, "direction", currentIndex === 1 ? "forward" : "both")
                }
                FieldMultiLine {
                    Layout.columnSpan: 2; Layout.fillWidth: true; dense: true; fieldHeight: 58
                    label: "关系背景"; value: root.selectedRelation ? root.selectedRelation.note || "" : ""
                    onEdited: text => { if (root.selectedRelation) root.relationFieldEdited(root.selectedRelation.id, "note", text) }
                }
            }
        }
    }
