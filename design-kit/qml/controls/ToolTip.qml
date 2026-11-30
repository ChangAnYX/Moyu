import QtQuick
import QtQuick.Templates as T

T.ToolTip {
    id: control
    x: parent ? (parent.width - implicitWidth) / 2 : 0
    y: -implicitHeight - 3
    padding: 6
    margins: 6
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    contentItem: Text {
        text: control.text
        color: Theme.text
        font.pixelSize: Theme.scaledFont(11)
    }
    background: Rectangle {
        color: Theme.panelRaised
        border.color: Theme.borderStrong
        radius: Theme.controlRadius
    }
}

