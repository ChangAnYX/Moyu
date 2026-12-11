pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import QtQuick.Window

T.Button {
    id: control

    // {id, icon, text}
    property var candidateCMD: []
    property int currentIndex: 0
    property bool popupOpensUpward: false
    property color contentColor: Theme.neutralText
    property color contentMutedColor: Theme.neutralTextMuted
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundColor: Theme.neutralSurface
    property color accentColor: Theme.accentSurface
    property real controlRadius: Theme.controlRadius
    property real panelRadius: Theme.panelRadius
    property int borderWidth: 1
    property color borderColor: Theme.neutralBorder

    readonly property var currentCommand: candidateCMD && currentIndex >= 0 && currentIndex < candidateCMD.length
                                          ? candidateCMD[currentIndex] : null
    readonly property var otherCommands: {
        const commands = []
        const source = Array.isArray(candidateCMD) ? candidateCMD : []
        for (let index = 0; index < source.length; ++index) {
            if (index !== currentIndex)
                commands.push({ sourceIndex: index, command: source[index] })
        }
        return commands
    }
    signal commandTriggered(string commandId)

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
        const desiredHeight = Math.min(otherCommands.length * 33
                                       + commandPopup.topPadding + commandPopup.bottomPadding, 260)
        _effectivePopupOpensUpward = popupOpensUpward || (below < desiredHeight && above > below)
        _popupAvailableHeight = Math.max(8, _effectivePopupOpensUpward ? above : below)
    }

    text: currentCommand && currentCommand.text !== undefined ? String(currentCommand.text) : ""
    implicitWidth: Math.max(150, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: 36
    leftPadding: 10
    rightPadding: 40
    hoverEnabled: true
    onClicked: {
        if (currentCommand)
            commandTriggered(String(currentCommand.id))
    }
    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Down && (event.modifiers & Qt.AltModifier))
                || event.key === Qt.Key_F4) {
            if (control.otherCommands.length > 0) {
                commandPopup.open()
                event.accepted = true
            }
        }
    }
    Behavior on _accentProgress {
        NumberAnimation { duration: Theme.motionNormal; easing.type: Easing.OutCubic }
    }

    contentItem: Item {
        implicitWidth: 22 + commandLabel.implicitWidth
        implicitHeight: 18
        Icon {
            id: commandIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            name: control.currentCommand && control.currentCommand.icon
                  ? String(control.currentCommand.icon) : ""
            size: 16
            width: 16
            height: 16
            color: control.enabled ? control.contentColor : control.contentDisabledColor
        }
        Text {
            id: commandLabel
            anchors.left: commandIcon.right
            anchors.leftMargin: 6
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: control.text
            color: control.enabled ? control.contentColor : control.contentDisabledColor
            font: control.font
            elide: Text.ElideRight
        }
    }
    background: Rectangle {
        color: !control.enabled ? control.backgroundDisabledColor
               : control.down ? control.backgroundPressedColor
               : control.hovered ? control.backgroundHoverColor : control.backgroundColor
        radius: control.controlRadius
        border.color: control.borderColor
        border.width: control.borderWidth
        Rectangle {
            width: parent.width * control._accentProgress
            height: 2
            x: (parent.width - width) / 2
            y: parent.height - height
            radius: Math.min(control.controlRadius, height / 2)
            color: control.accentColor
        }
    }

    MouseArea {
        id: arrowArea
        parent: control
        anchors.right: parent.right
        width: 30
        height: parent.height
        z: 1
        enabled: control.enabled && control.otherCommands.length > 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: commandPopup.visible ? commandPopup.close() : commandPopup.open()
        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: parent.height * 0.80
            color: control.borderColor
        }
        Icon {
            anchors.centerIn: parent
            name: commandPopup.visible ? "chevronUp" : "chevronDown"
            size: 12
            color: arrowArea.enabled ? control.contentMutedColor : control.contentDisabledColor
        }
    }

    T.Popup {
        id: commandPopup
        popupType: T.Popup.Item
        y: control._effectivePopupOpensUpward ? -height - 2 : control.height + 2
        width: control.width
        height: Math.min(Math.max(contentItem.implicitHeight, control.otherCommands.length * 33)
                         + topPadding + bottomPadding, 260, control._popupAvailableHeight)
        padding: 4
        closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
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
            model: control.otherCommands
            interactive: contentHeight > height
            transform: [
                Scale {
                    id: popupContentScale
                    origin.y: control._effectivePopupOpensUpward ? popupContent.height : 0
                },
                Translate { id: popupContentOffset }
            ]
            delegate: T.ItemDelegate {
                id: optionDelegate
                required property var modelData
                width: ListView.view.width
                implicitHeight: 33
                hoverEnabled: true
                leftPadding: 10
                rightPadding: 10
                onClicked: {
                    const selected = modelData
                    control.currentIndex = selected.sourceIndex
                    commandPopup.close()
                    control.commandTriggered(String(selected.command.id))
                }
                contentItem: Item {
                    implicitWidth: 24 + optionText.implicitWidth
                    implicitHeight: 18
                    Icon {
                        id: optionIcon
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        name: optionDelegate.modelData.command.icon
                              ? String(optionDelegate.modelData.command.icon) : ""
                        size: 16
                        width: 16
                        height: 16
                        color: control.contentColor
                    }
                    Text {
                        id: optionText
                        anchors.left: optionIcon.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(optionDelegate.modelData.command.text)
                        color: control.contentColor
                        font: control.font
                        elide: Text.ElideRight
                    }
                }
                background: Rectangle {
                    color: optionDelegate.down ? control.backgroundPressedColor
                           : optionDelegate.hovered ? control.backgroundHoverColor : "transparent"
                    radius: control.controlRadius
                }
            }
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
