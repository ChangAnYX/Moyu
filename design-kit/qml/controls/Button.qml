pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    property bool primary: false
    property bool active: false

    property string iconName: ""
    property bool iconOnRight: false

    property color contentColor: !enabled ? (primary ? Theme.accentTextDisabled : Theme.neutralTextDisabled)
                                 : primary ? Theme.accentText : Theme.neutralText
    readonly property bool iconOnly: (iconName.length > 0 || icon.source.toString().length > 0)
                                     && text.length === 0

    font.pixelSize: 13
    font.weight: primary ? Font.DemiBold : Font.Medium
    spacing: 4
    implicitHeight: 35
    icon.width: 15
    icon.height: 15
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
                width: control.icon.width
                height: control.icon.height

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
                    size: width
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
        radius: Theme.controlRadius
        border.width: 1
        border.color: !control.enabled ? Theme.neutralBorder
                      : control.active ? Theme.accentHover
                      : control.primary ? Theme.accentSurface : Theme.neutralBorder
        color: !control.enabled ? (control.primary ? Theme.accentDisabled : Theme.neutralDisabled)
               : control.primary ? (control.down ? Theme.accentPressed
                                  : control.hovered ? Theme.accentHover : Theme.accentSurface)
               : control.down ? Theme.neutralPressed
               : control.active ? Theme.neutralPressed
               : control.hovered ? Theme.neutralHover : Theme.neutralSurface
    }
}
