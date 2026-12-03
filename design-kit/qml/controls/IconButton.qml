import QtQuick
import QtQuick.Templates as T

T.Button {
    id: root
    property string glyph: ""
    property string iconName: ""
    property int iconSize: 17
    property string hint: ""
    property bool selected: false

    implicitWidth: 32
    implicitHeight: 42
    padding: 0
    hoverEnabled: true

    contentItem: Item {
        Image {
            anchors.centerIn: parent
            width: 16
            height: 16
            source: root.icon.source
            sourceSize.width: 16
            sourceSize.height: 16
            fillMode: Image.PreserveAspectFit
            visible: root.iconName.length === 0 && root.icon.source.toString().length > 0
        }
        Icon {
            anchors.fill: parent
            name: root.iconName
            size: root.iconSize
            color: root.enabled ? Theme.neutralText : Theme.neutralTextDisabled
        }
        Text {
            anchors.fill: parent
            visible: root.iconName.length === 0 && root.icon.source.toString().length === 0
            text: root.glyph
            color: root.enabled ? Theme.neutralText : Theme.neutralTextDisabled
            font.family: "Segoe UI Symbol"
            font.pixelSize: root.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    background: Rectangle {
        radius: Theme.controlRadius
        color: !root.enabled ? Theme.neutralDisabled
             : root.down ? Theme.neutralPressed
             : root.hovered ? Theme.neutralHover
             : root.selected ? Theme.neutralPressed : "transparent"
    }
    ToolTip {
        parent: root
        delay: 550
        visible: root.hovered && root.hint.length > 0
        text: root.hint
    }
}
