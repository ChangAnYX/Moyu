pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.ComboBox {
    id: control
    implicitWidth: Math.max(120, implicitContentWidth + leftPadding + rightPadding + 18)
    implicitHeight: 36
    leftPadding: 10
    rightPadding: 24
    hoverEnabled: true

    contentItem: Text {
        text: control.displayText
        color: control.enabled ? Appearance.text : Appearance.dim
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Text {
        text: "⌄"
        color: Appearance.muted
        font.pixelSize: 17
        x: control.width - width - 9
        y: (control.height - height) / 2 - 2
    }
    background: Rectangle {
        color: control.down || control.hovered ? Appearance.panelHover : Appearance.panelRaised
        radius: Appearance.controlRadius
        border.width: control.visualFocus ? 1 : 0
        border.color: Appearance.blue
    }
    delegate: T.ItemDelegate {
        id: optionDelegate
        required property int index
        width: ListView.view.width
        implicitHeight: Appearance.menuItemHeight
        highlighted: control.highlightedIndex === index
        hoverEnabled: true
        contentItem: Text {
            text: control.textAt(optionDelegate.index)
            color: Appearance.text
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            leftPadding: 10
        }
        background: Rectangle {
            color: optionDelegate.highlighted ? Appearance.panelHover : "transparent"
            radius: Appearance.controlRadius
        }
    }
    popup: T.Popup {
        y: control.height + 2
        width: control.width
        height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 260)
        padding: 4
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
        }
        background: Rectangle {
            color: Appearance.panel
            border.color: Appearance.borderStrong
            radius: Appearance.radius
        }
    }
}
