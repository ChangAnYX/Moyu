import QtQuick
import QtQuick.Templates as T

Item {
    id: root
    implicitWidth: 0
    property string label: ""
    property string value: ""
    property alias currentText: input.text
    property string placeholder: ""
    property bool multiline: false
    property bool dense: false
    property int minimumMultilineHeight: 72
    property int maximumMultilineHeight: 480
    property int fieldHeight: multiline ? 92 : 40
    signal edited(string text)
    implicitHeight: labelText.implicitHeight + (dense ? 6 : Theme.controlSpacing) + root.fieldHeight
    Text {
        id: labelText
        anchors.top: parent.top
        text: root.label
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(root.dense ? 11 : 12)
        font.weight: Font.DemiBold
    }
    Rectangle {
        anchors.top: labelText.bottom
        anchors.topMargin: root.dense ? 6 : Theme.controlSpacing
        width: root.width
        height: root.fieldHeight
        radius: root.dense ? 5 : Theme.controlRadius
        color: Theme.inputBackground
        border.width: input.activeFocus ? 1.5 : 1
        border.color: input.activeFocus ? Theme.blue : Theme.borderStrong
        Flickable {
            id: textScroll
            anchors.fill: parent
            anchors.margins: Theme.hairlineGap
            clip: true
            contentWidth: width
            contentHeight: input.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool contentOverflows: root.multiline
                                                    && contentHeight > height
            interactive: contentOverflows
            T.ScrollBar.vertical: ScrollBar {
                id: verticalScrollBar
                parent: textScroll
                x: textScroll.width - width
                height: textScroll.height
                policy: textScroll.contentOverflows ? T.ScrollBar.AsNeeded : T.ScrollBar.AlwaysOff
            }
            T.ScrollBar.horizontal: ScrollBar {
                policy: T.ScrollBar.AlwaysOff
            }
            TextArea {
                id: input
                width: textScroll.width - (root.multiline
                                           ? verticalScrollBar.width + Theme.microSpacing : 0)
                implicitHeight: Math.max(textScroll.height,
                                         contentHeight + topPadding + bottomPadding)
                text: root.value
                placeholderText: root.placeholder
                color: Theme.text
                placeholderTextColor: Theme.dim
                font.pixelSize: Theme.scaledFont(root.dense ? 11 : 13)
                wrapMode: TextEdit.Wrap
                verticalAlignment: root.multiline ? TextEdit.AlignTop : TextEdit.AlignVCenter
                selectByMouse: true
                persistentSelection: true
                leftPadding: root.dense ? 9 : Theme.controlSpacing
                rightPadding: root.dense ? 9 : Theme.controlSpacing
                topPadding: root.multiline ? (root.dense ? 8 : Theme.controlSpacing) : 0
                bottomPadding: root.multiline ? (root.dense ? 8 : Theme.controlSpacing) : 0
                background: Item {
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: input.leftPadding
                        anchors.rightMargin: input.rightPadding
                        anchors.topMargin: input.topPadding
                        text: input.placeholderText
                        color: Theme.dim
                        font: input.font
                        visible: input.length === 0
                    }
                }
                onTextChanged: if (activeFocus)
                    root.edited(text)
            }
        }
        MouseArea {
            id: resizeHandle
            visible: root.multiline
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 18
            height: 18
            cursorShape: Qt.SizeVerCursor
            preventStealing: true
            property real startY: 0
            property int startHeight: 0
            onPressed: mouse => {
                startY = mouse.y
                startHeight = root.fieldHeight
            }
            onPositionChanged: mouse => {
                if (pressed)
                    root.fieldHeight = Math.max(root.minimumMultilineHeight,
                                                Math.min(root.maximumMultilineHeight,
                                                         startHeight + mouse.y - startY))
            }
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 4
                anchors.bottomMargin: 4
                width: 9
                height: 1
                color: Theme.dim
                rotation: -45
                transformOrigin: Item.Right
            }
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 4
                anchors.bottomMargin: 8
                width: 6
                height: 1
                color: Theme.dim
                rotation: -45
                transformOrigin: Item.Right
            }
        }
    }
}
