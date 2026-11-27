import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    property bool primary: false
    property bool compact: false
    property bool iconOnRight: false
    readonly property bool iconOnly: icon.source.toString().length > 0 && text.length === 0
    implicitHeight: Appearance.buttonHeight
    implicitWidth: Math.max(implicitContentWidth + 24, iconOnly ? 35 : compact ? 56 : 82)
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
                color: control.primary ? Appearance.primaryText : Appearance.text
                font.pixelSize: 12
                font.weight: control.primary ? Font.DemiBold : Font.Medium
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    background: Rectangle {
        radius: Appearance.controlRadius
        color: control.primary
               ? (control.down || control.hovered ? Appearance.blueStrong : Appearance.blue)
               : (control.down || control.hovered ? Appearance.panelHover : Appearance.panelRaised)
    }
}
