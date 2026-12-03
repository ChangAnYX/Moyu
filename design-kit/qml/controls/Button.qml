pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    property bool primary: false
    property bool active: false
    property bool iconOnRight: false
    property string iconName: ""

    property color contentColor: !enabled ? Theme.dim : primary ? Theme.primaryText : Theme.text
    readonly property bool iconOnly: (iconName.length > 0 || icon.source.toString().length > 0)
                                     && text.length === 0
    readonly property int buttonIconSize: 16
    font.pixelSize: Theme.scaledFont(12)
    font.weight: primary ? Font.DemiBold : Font.Medium
    spacing: 5
    implicitHeight: Theme.buttonHeight
    implicitWidth: Math.max(implicitContentWidth + 24, iconOnly ? 35 : 82)
    hoverEnabled: true
    contentItem: Item {
        implicitWidth: (buttonIconSlot.visible ? buttonIconSlot.width : 0)
                       + (buttonLabel.visible ? buttonLabel.implicitWidth : 0)
                       + (buttonIconSlot.visible && buttonLabel.visible ? contents.spacing : 0)
        implicitHeight: Math.max(buttonIconSlot.visible ? buttonIconSlot.height : 0,
                                 buttonLabel.visible ? buttonLabel.implicitHeight : 0)

        Row {
            id: contents
            anchors.centerIn: parent
            height: Math.max(buttonIconSlot.visible ? buttonIconSlot.height : 0,
                             buttonLabel.visible ? buttonLabel.implicitHeight : 0)
            spacing: control.spacing
            layoutDirection: control.iconOnRight ? Qt.RightToLeft : Qt.LeftToRight

            Item {
                id: buttonIconSlot
                visible: control.iconName.length > 0 || control.icon.source.toString().length > 0
                anchors.verticalCenter: contents.verticalCenter
                width: control.icon.width > 0 ? control.icon.width : control.buttonIconSize
                height: control.icon.height > 0 ? control.icon.height : control.buttonIconSize

                Image {
                    anchors.fill: parent
                    visible: control.iconName.length === 0 && control.icon.source.toString().length > 0
                    source: control.icon.source
                    sourceSize.width: width
                    sourceSize.height: height
                    fillMode: Image.PreserveAspectFit
                }
                Icon {
                    anchors.fill: parent
                    name: control.iconName
                    size: Math.min(parent.width, parent.height)
                    color: control.contentColor
                }
            }

            Text {
                id: buttonLabel
                visible: control.text.length > 0
                text: control.text
                anchors.verticalCenter: contents.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, control.availableWidth
                           - (buttonIconSlot.visible ? buttonIconSlot.width + contents.spacing : 0)))
                color: control.contentColor
                font: control.font
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    background: Rectangle {
        radius: Theme.radius
        opacity: control.enabled ? 1 : 0.45
        border.width: 1
        border.color: control.active ? Theme.selectionBorder
                      : control.primary ? Theme.blue : Theme.border
        color: control.primary ? (control.down || control.hovered ? (Theme.isLight ? Qt.darker(Theme.blue, 1.18) : Qt.lighter(Theme.blue, 1.12)) : Theme.blue)
               : control.active ? Theme.blueWash
               : (control.down || control.hovered ? Theme.panelHover : Theme.panelRaised)
    }
}
