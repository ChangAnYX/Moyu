import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    property bool primary: false
    property bool compact: false
    property bool active: false
    property bool sourceLink: false
    property bool iconOnRight: false
    readonly property bool iconOnly: icon.source.toString().length > 0 && text.length === 0
    implicitHeight: sourceLink ? 20 : compact ? Theme.compactButtonHeight : Theme.buttonHeight
    implicitWidth: Math.max(implicitContentWidth + (sourceLink ? 12 : compact ? 18 : 24),
                            iconOnly ? 35 : compact ? 0 : 82)
    hoverEnabled: true
    contentItem: Item {
        implicitWidth: (buttonIcon.visible ? buttonIcon.width : 0)
                       + (buttonLabel.visible ? buttonLabel.implicitWidth : 0)
                       + (buttonIcon.visible && buttonLabel.visible ? contents.spacing : 0)
        implicitHeight: Math.max(buttonIcon.visible ? buttonIcon.height : 0,
                                 buttonLabel.visible ? buttonLabel.implicitHeight : 0)

        Row {
            id: contents
            anchors.centerIn: parent
            spacing: 6
            layoutDirection: control.iconOnRight ? Qt.RightToLeft : Qt.LeftToRight

            Image {
                id: buttonIcon
                visible: control.icon.source.toString().length > 0
                source: control.icon.source
                y: Math.round((contents.height - height) / 2)
                width: control.icon.width > 0 ? control.icon.width : 16
                height: control.icon.height > 0 ? control.icon.height : 16
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
            }

            Text {
                id: buttonLabel
                visible: control.text.length > 0
                text: control.text
                y: Math.round((contents.height - height) / 2)
                width: Math.min(implicitWidth, Math.max(0, control.availableWidth
                           - (buttonIcon.visible ? buttonIcon.width + contents.spacing : 0)))
                color: !control.enabled ? Theme.dim : control.sourceLink ? Theme.buttonSourceLinkText
                       : control.primary ? Theme.primaryText : control.active ? Theme.buttonActiveText : Theme.text
                font.pixelSize: Theme.scaledFont(control.sourceLink ? 9 : control.compact ? 11 : 12)
                font.weight: control.primary ? Font.DemiBold : Font.Medium
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    background: Rectangle {
        radius: control.sourceLink ? Theme.buttonSourceLinkRadius : Theme.controlRadius
        opacity: control.enabled ? 1 : 0.45
        border.width: 1
        border.color: control.sourceLink ? (control.hovered ? Theme.buttonSourceLinkHoverBorder
                                                           : Theme.buttonSourceLinkBorder)
                      : control.active ? Theme.buttonActiveBorder
                      : control.primary ? Theme.blue : Theme.border
        color: control.sourceLink ? Theme.buttonSourceLinkSurface
               : control.primary ? (control.down || control.hovered ? Theme.blueStrong : Theme.blue)
               : control.active ? Theme.buttonActiveSurface
               : (control.down || control.hovered ? Theme.panelHover : Theme.panelRaised)
    }
}
