pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import QtQuick.Window

T.ComboBox {
    id: control

    property bool popupOpensUpward: false
    property bool multiSelect: false
    property int borderWidth: 1
    property color contentColor: Theme.neutralText
    property color contentMutedColor: Theme.neutralTextMuted
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property color accentColor: Theme.accentSurface
    property color accentContentColor: Theme.accentText
    property real controlRadius: Theme.controlRadius
    property real panelRadius: Theme.panelRadius

    property var selectedIndices: []
    property string multiSelectPlaceholder: qsTr("请选择")
    readonly property var selectedTexts: selectedIndices.filter(index => index >= 0 && index < count)
                                                  .map(index => textAt(index))
    property real _accentProgress: 0
    property bool _effectivePopupOpensUpward: false
    property real _popupAvailableHeight: 260

    function updatePopupPlacement() {
        const popupWindow = Window.window
        if (!popupWindow) {
            _effectivePopupOpensUpward = popupOpensUpward
            _popupAvailableHeight = 260
            return
        }

        const above = Math.max(0, mapToItem(null, 0, 0).y - 2)
        const below = Math.max(0, popupWindow.height - mapToItem(null, 0, height).y - 2)
        const desiredHeight = Math.min(Math.max(popupContent.implicitHeight, count * 33)
                                       + control.popup.topPadding + control.popup.bottomPadding, 260)
        _effectivePopupOpensUpward = popupOpensUpward || (below < desiredHeight && above > below)
        _popupAvailableHeight = Math.max(8, _effectivePopupOpensUpward ? above : below)
    }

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
        color: control.enabled ? control.contentColor : control.contentDisabledColor
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon {
        name: control.popup.visible ? "chevronUp" : "chevronDown"
        color: control.enabled ? control.contentMutedColor : control.contentDisabledColor
        size: 12
        width: 16
        height: 16
        x: control.width - width - 9
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: !control.enabled ? control.backgroundDisabledColor
               : control.down ? control.backgroundPressedColor
               : control.hovered ? control.backgroundHoverColor : control.backgroundColor
        radius: control.controlRadius
        border.width: control.borderWidth
        border.color: control.borderColor
        Rectangle {
            width: parent.width * control._accentProgress
            height: 2
            x: (parent.width - width) / 2
            y: parent.height - height
            radius: Math.min(control.controlRadius, height / 2)
            color: control.accentColor
        }
    }
    delegate: T.ItemDelegate {
        id: optionDelegate
        required property int index
        width: ListView.view.width
        implicitHeight: 33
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
            radius: Math.min(control.controlRadius, 4)
            color: optionDelegate.checked ? control.accentColor : control.backgroundColor
            border.width: optionDelegate.checked ? 0 : 1
            border.color: control.borderColor
            Icon {
                anchors.centerIn: parent
                name: "checkMark"
                size: 12
                color: control.accentContentColor
                visible: optionDelegate.checked
            }
        }
        contentItem: Text {
            text: control.textAt(optionDelegate.index)
            color: control.contentColor
            font: control.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            leftPadding: control.multiSelect ? optionDelegate.indicator.width + 8 : 0
        }
        background: Rectangle {
            color: optionDelegate.highlighted || optionDelegate.hovered || multiClickArea.containsMouse
                   ? control.backgroundHoverColor : "transparent"
            radius: control.controlRadius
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
        y: control._effectivePopupOpensUpward ? -height - 2 : control.height + 2
        width: control.width
        height: Math.min(Math.max(contentItem.implicitHeight, control.count * 33)
                         + topPadding + bottomPadding, 260, control._popupAvailableHeight)
        padding: 4
        onAboutToShow: {
            control.updatePopupPlacement()
            control._accentProgress = 1
        }
        onAboutToHide: control._accentProgress = 0
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.5; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupBackgroundScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupContentScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupBackgroundOffset; property: "y"; from: control._effectivePopupOpensUpward ? 10 : 0; to: 0; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: popupContentOffset; property: "y"; from: control._effectivePopupOpensUpward ? 10 : 0; to: 0; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0.5; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupBackgroundScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupContentScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupBackgroundOffset; property: "y"; from: 0; to: control._effectivePopupOpensUpward ? 10 : 0; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: popupContentOffset; property: "y"; from: 0; to: control._effectivePopupOpensUpward ? 10 : 0; duration: Theme.motionNormal; easing.type: Easing.InCubic }
            }
        }
        contentItem: ListView {
            id: popupContent
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            transform: [
                Scale {
                    id: popupContentScale
                    origin.y: control._effectivePopupOpensUpward ? popupContent.height : 0
                },
                Translate { id: popupContentOffset }
            ]
        }
        background: Rectangle {
            id: popupBackground
            color: control.backgroundColor
            border.color: control.borderColor
            radius: control.panelRadius
            transform: [
                Scale {
                    id: popupBackgroundScale
                    origin.y: control._effectivePopupOpensUpward ? popupBackground.height : 0
                },
                Translate { id: popupBackgroundOffset }
            ]
        }
    }
}
