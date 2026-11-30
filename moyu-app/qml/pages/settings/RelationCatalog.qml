import QtQuick
import QtQuick.Layouts
import DesignKit as DK

Rectangle {
    id: root
    property var relations: []
    property string selectedRelationId: ""
    property bool catalogOpen: false
    signal relationSelected(string id)

    Layout.fillWidth: true
    implicitHeight: catalogContents.implicitHeight + 20
    radius: 7
    color: "#263139"
    border.color: "#405259"
    ColumnLayout {
        id: catalogContents
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 8
        DK.Button {
            text: (root.catalogOpen ? "▾" : "▸") + " 所有关系类型 · " + root.relations.length
            compact: true
            onClicked: root.catalogOpen = !root.catalogOpen
        }
        Flow {
            visible: root.catalogOpen
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            spacing: 7
            Repeater {
                model: root.catalogOpen ? root.relations : []
                delegate: DK.Button {
                    required property var modelData
                    text: modelData.label + " · " + modelData.status
                    compact: true
                    primary: root.selectedRelationId === modelData.id
                    onClicked: root.relationSelected(modelData.id)
                }
            }
        }
    }
}
