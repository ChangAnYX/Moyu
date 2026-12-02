pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.ComboBox {
    id: control
    property bool popupOpensUpward: false
    property bool multiSelect: false
    property int borderWidth: 1
    property var selectedIndices: []
    property string multiSelectPlaceholder: qsTr("请选择")
    readonly property var selectedTexts: selectedIndices.filter(index => index >= 0 && index < count)
                                                  .map(index => textAt(index))
    property real _accentProgress: 0

    function toggleIndex(index) {
        if (index < 0 || index >= count)
            return
        const next = selectedIndices.slice()
        const position = next.indexOf(index)
        if (position < 0)
            next.push(index)
        else
            next.splice(position, 1)
        next.sort((a, b) => a - b)
        selectedIndices = next
    }

    implicitWidth: Math.max(180, implicitContentWidth + leftPadding + rightPadding + 18)
    implicitHeight: 36
    leftPadding: 10
    rightPadding: 24
    hoverEnabled: true
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        if (!multiSelect || !popup.visible || highlightedIndex < 0)
            return
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            toggleIndex(highlightedIndex)
            event.accepted = true
        }
    }

    Behavior on _accentProgress {
        NumberAnimation { duration: Theme.motionNormal; easing.type: Easing.OutCubic }
    }

    contentItem: Text {
        text: control.multiSelect
              ? (control.selectedTexts.length > 0 ? control.selectedTexts.join(", ") : control.multiSelectPlaceholder)
              : control.displayText
        color: control.enabled ? Theme.text : Theme.dim
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon {
        name: control.popup.visible ? "chevronUp" : "chevronDown"
        color: Theme.muted
        size: 12
        width: 16
        height: 16
        x: control.width - width - 9
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: control.down || control.hovered ? Theme.panelHover : Theme.panelRaised
        radius: Theme.radius
        border.width: control.borderWidth
        border.color: Theme.border
        Rectangle {
            width: parent.width * control._accentProgress
            height: 2
            x: (parent.width - width) / 2
            y: parent.height - height
            radius: Math.min(Theme.radius, height / 2)
            color: Theme.blue
        }
    }
    delegate: T.ItemDelegate {
        id: optionDelegate
        required property int index
        width: ListView.view.width
        implicitHeight: Theme.menuItemHeight
        highlighted: control.highlightedIndex === index
        hoverEnabled: true
        checkable: control.multiSelect
        checked: control.multiSelect && control.selectedIndices.indexOf(index) !== -1
        leftPadding: 10
        rightPadding: 10
        indicator: Rectangle {
            implicitWidth: 17
            implicitHeight: 17
            x: optionDelegate.leftPadding
            y: (optionDelegate.height - height) / 2
            visible: control.multiSelect
            radius: Math.min(Theme.radius, 4)
            color: optionDelegate.checked ? Theme.blue : Theme.panelRaised
            border.width: optionDelegate.checked ? 0 : 1
            border.color: Theme.borderStrong
            Icon {
                anchors.centerIn: parent
                name: "checkMark"
                size: 12
                color: Theme.primaryText
                visible: optionDelegate.checked
            }
        }
        contentItem: Text {
            text: control.textAt(optionDelegate.index)
            color: Theme.text
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            leftPadding: control.multiSelect ? optionDelegate.indicator.width + 8 : 0
        }
        background: Rectangle {
            color: optionDelegate.highlighted || optionDelegate.hovered || multiClickArea.containsMouse
                   ? Theme.panelHover : "transparent"
            radius: Theme.radius
        }
        MouseArea {
            id: multiClickArea
            anchors.fill: parent
            z: 1
            enabled: control.multiSelect
            hoverEnabled: true
            onClicked: control.toggleIndex(optionDelegate.index)
        }
    }
    popup: T.Popup {
        popupType: T.Popup.Item
        y: control.popupOpensUpward ? -height - 2 : control.height + 2
        width: control.width
        height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 260)
        padding: 4
        onAboutToShow: control._accentProgress = 1
        onAboutToHide: control._accentProgress = 0
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.5; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupBackgroundScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupContentScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0.5; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupBackgroundScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupContentScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
            }
        }
        contentItem: ListView {
            id: popupContent
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            transform: Scale {
                id: popupContentScale
                origin.y: control.popupOpensUpward ? popupContent.height : 0
            }
        }
        background: Rectangle {
            id: popupBackground
            color: Theme.panel
            border.color: Theme.borderStrong
            radius: Theme.radius
            transform: Scale {
                id: popupBackgroundScale
                origin.y: control.popupOpensUpward ? popupBackground.height : 0
            }
        }
    }
}
