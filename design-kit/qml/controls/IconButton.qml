import QtQuick
import QtQuick.Templates as T

T.Button {
    id: root

    property string glyph: ""
    property string iconName: ""
    property int iconSize: 17
    property string hint: ""
    property bool selected: false
    property int borderWidth: 0
    property color borderColor: Theme.neutralBorder
    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundHoverColor: Theme.neutralHover
    property real controlRadius: Theme.controlRadius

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
            color: root.enabled ? root.contentColor : root.contentDisabledColor
        }
        Text {
            anchors.fill: parent
            visible: root.iconName.length === 0 && root.icon.source.toString().length === 0
            text: root.glyph
            color: root.enabled ? root.contentColor : root.contentDisabledColor
            font.family: "Segoe UI Symbol"
            font.pixelSize: root.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    background: Rectangle {
        border.width: root.borderWidth
        border.color: root.borderColor
        radius: root.controlRadius
        color: !root.enabled ? root.backgroundDisabledColor
             : root.down ? root.backgroundPressedColor
             : root.hovered ? root.backgroundHoverColor
             : root.selected ? root.backgroundPressedColor : "transparent"
    }
    ToolTip {
        parent: root
        delay: 550
        visible: root.hovered && root.hint.length > 0
        text: root.hint
    }
}
