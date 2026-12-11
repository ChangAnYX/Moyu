pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.TextArea {
    id: control

    property bool resizable: false
    property Item resizeHandleHost: control
    property int minimumResizeHeight: 36
    property int maximumResizeHeight: 480
    property real _resizedHeight: 0
    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color selectionBackgroundColor: Theme.neutralPressed
    property color selectedContentColor: Theme.neutralText
    property color backgroundColor: Theme.neutralSurface
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color borderColor: Theme.neutralBorder
    property color activeBorderColor: Theme.accentSurface
    property real controlRadius: Theme.controlRadius
    signal resizeRequested(real height)

    implicitWidth: Math.max(140, contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(36, contentHeight + topPadding + bottomPadding, _resizedHeight)
    padding: 9
    wrapMode: TextEdit.Wrap
    color: enabled ? contentColor : contentDisabledColor
    placeholderTextColor: contentDisabledColor
    selectionColor: selectionBackgroundColor
    selectedTextColor: selectedContentColor

    background: Rectangle {
        radius: control.controlRadius
        border.width: control.activeFocus ? 1.5 : 1
        border.color: control.activeFocus ? control.activeBorderColor : control.borderColor
        color: !control.enabled ? control.backgroundDisabledColor
               : control.activeFocus ? control.backgroundColor
               : control.hovered ? control.backgroundHoverColor : control.backgroundColor
        Text {
            anchors.fill: parent
            anchors.margins: control.padding
            text: control.placeholderText
            color: control.placeholderTextColor
            font: control.font
            wrapMode: Text.Wrap
            visible: control.length === 0 && control.preeditText.length === 0
        }
    }

    MouseArea {
        id: resizeHandle
        parent: control.resizeHandleHost
        visible: control.resizable
        enabled: visible
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 18
        height: 18
        z: 2
        hoverEnabled: true
        cursorShape: Qt.SizeVerCursor
        preventStealing: true
        property real startSceneY: 0
        property real startHeight: 0
        onPressed: mouse => {
            startSceneY = mapToItem(null, mouse.x, mouse.y).y
            startHeight = parent.height
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return
            const sceneY = mapToItem(null, mouse.x, mouse.y).y
            const nextHeight = Math.max(control.minimumResizeHeight,
                                        Math.min(control.maximumResizeHeight,
                                                 Math.round(startHeight + sceneY - startSceneY)))
            if (control.resizeHandleHost === control) {
                control._resizedHeight = nextHeight
                control.Layout.preferredHeight = nextHeight
                control.height = nextHeight
            }
            control.resizeRequested(nextHeight)
        }
        Icon {
            anchors.centerIn: parent
            name: "gripperResize"
            size: 12
            color: control.contentDisabledColor
            opacity: resizeHandle.containsMouse ? 0.9 : 0.6
        }
    }
}

