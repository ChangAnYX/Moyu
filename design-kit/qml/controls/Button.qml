pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control

    property bool primary: false
    property bool active: false

    property int borderWidth: 1
    property color borderColor: Theme.neutralBorder
    property color primaryContentColor: Theme.accentText
    property color primaryDisabledContentColor: Theme.accentTextDisabled
    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color accentHoverColor: Theme.accentHover
    property color accentColor: Theme.accentSurface
    property color accentDisabledColor: Theme.accentDisabled
    property color accentPressedColor: Theme.accentPressed
    property color backgroundColor: Theme.neutralSurface
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundDisabledColor: Theme.neutralDisabled
    property real controlRadius: Theme.controlRadius

    property string iconName: ""
    property bool iconOnRight: false

    readonly property color resolvedContentColor: !enabled
                                                 ? (primary ? primaryDisabledContentColor : contentDisabledColor)
                                                 : primary ? primaryContentColor : contentColor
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
                    color: control.resolvedContentColor
                }
            }

            Text {
                id: buttonLabel
                visible: control.text.length > 0
                text: control.text
                anchors.verticalCenter: contents.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, control.availableWidth
                           - (buttonIconSlot.visible ? buttonIconSlot.width + contents.spacing : 0)))
                color: control.resolvedContentColor
                font: control.font
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    background: Rectangle {
        radius: control.controlRadius
        border.width: control.borderWidth
        border.color: !control.enabled ? control.borderColor
                      : control.active ? control.accentHoverColor
                      : control.primary ? control.accentColor : control.borderColor
        color: !control.enabled ? (control.primary ? control.accentDisabledColor : control.backgroundDisabledColor)
               : control.primary ? (control.down ? control.accentPressedColor
                                  : control.hovered ? control.accentHoverColor : control.accentColor)
               : control.down ? control.backgroundPressedColor
               : control.active ? control.backgroundPressedColor
               : control.hovered ? control.backgroundHoverColor : control.backgroundColor
    }
}
