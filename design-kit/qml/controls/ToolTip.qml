import QtQuick
import QtQuick.Templates as T

T.ToolTip {
    id: control

    property color contentColor: Theme.neutralText
    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property real panelRadius: Theme.panelRadius
    property int fontSize: 11

    x: parent ? (parent.width - implicitWidth) / 2 : 0
    y: -implicitHeight - 3
    padding: 6
    margins: 6
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    contentItem: Text {
        text: control.text
        color: control.contentColor
        font.pixelSize: control.fontSize
    }
    background: Rectangle {
        color: control.backgroundColor
        border.color: control.borderColor
        radius: control.panelRadius
    }
}

