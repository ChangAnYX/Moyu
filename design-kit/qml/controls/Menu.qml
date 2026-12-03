import QtQuick
import QtQuick.Templates as T

T.Menu {
    id: control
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
        color: Theme.neutralSurface
        border.color: Theme.neutralBorder
        radius: Theme.panelRadius
    }
}
