import QtQuick
import QtQuick.Controls as QQC
import DesignKit as DK
QQC.Button {
    id: root
    property string glyph: ""
    property string hint: ""
    property bool selected: false
    property bool danger: false
    property bool caption: false

    implicitWidth: caption ? 46 : 32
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
            visible: root.icon.source.toString().length > 0
        }

        Text {
            anchors.fill: parent
            visible: root.icon.source.toString().length === 0
            text: root.glyph
            color: root.enabled ? DK.Theme.text : DK.Theme.dim
            font.family: "Segoe UI Symbol"
            font.pixelSize: root.caption ? 16 : 17
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    background: Rectangle {
        radius: root.caption ? 0 : DK.Theme.controlRadius
        color: root.danger && (root.hovered || root.down) ? DK.Theme.danger
             : root.down || root.hovered ? DK.Theme.panelHover
             : root.selected ? DK.Theme.blueWash : "transparent"
    }
    DK.ToolTip {
        parent: root
        delay: 550
        visible: root.hovered && root.hint.length > 0
        text: root.hint
    }
}

