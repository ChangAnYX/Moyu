import QtQuick
import QtQuick.Layouts
import DesignKit as DK

Rectangle {
    id: root
    enum View { Collapsed, Expanded }
    property var relations: []
    property string selectedRelationId: ""
    property int viewIndex: RelationCatalog.Collapsed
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
            iconName: root.viewIndex === RelationCatalog.Expanded ? "chevronDown" : "chevronRight"
            text: qsTr("所有关系类型 · %1").arg(root.relations.length)
            compact: true
            onClicked: root.viewIndex = root.viewIndex === RelationCatalog.Collapsed
                       ? RelationCatalog.Expanded : RelationCatalog.Collapsed
        }
        Flow {
            visible: root.viewIndex === RelationCatalog.Expanded
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            spacing: 7
            Repeater {
                model: root.viewIndex === RelationCatalog.Expanded ? root.relations : []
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
