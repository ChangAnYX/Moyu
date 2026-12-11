import QtQuick
import QtQuick.Templates as T

T.Menu {
    id: control

    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property real panelRadius: Theme.panelRadius

    implicitWidth: Math.max(170, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    padding: 5
    margins: 6
    delegate: MenuItem { }
    contentItem: ListView {
        implicitHeight: contentHeight
        model: control.contentModel
        currentIndex: control.currentIndex
        interactive: contentHeight > height
        clip: true
    }
    background: Rectangle {
        color: control.backgroundColor
        border.color: control.borderColor
        radius: control.panelRadius
    }
}
