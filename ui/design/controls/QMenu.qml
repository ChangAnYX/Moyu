import QtQuick
import QtQuick.Templates as T

T.Menu {
    id: control
    implicitWidth: Math.max(170, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    padding: 5
    margins: 6
    delegate: QMenuItem { }
    contentItem: ListView {
        implicitHeight: contentHeight
        model: control.contentModel
        currentIndex: control.currentIndex
        interactive: contentHeight > height
        clip: true
    }
    background: Rectangle {
        color: Appearance.panel
        border.color: Appearance.borderStrong
        radius: Appearance.radius
    }
}
