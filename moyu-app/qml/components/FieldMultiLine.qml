import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import DesignKit as DK

Item {
    id: root
    Layout.alignment: Qt.AlignTop
    implicitWidth: 0
    property string label: ""
    property string value: ""
    property alias currentText: input.text
    property string placeholder: ""
    property bool dense: false
    property int minimumMultilineHeight: 72
    property int maximumMultilineHeight: 480
    property int fieldHeight: 92
    signal edited(string text)

    implicitHeight: labelText.implicitHeight + (dense ? 6 : AppTheme.controlSpacing) + fieldHeight

    Text {
        id: labelText
        anchors.top: parent.top
        text: root.label
        color: DK.Theme.muted
        font.pixelSize: DK.Theme.scaledFont(root.dense ? 11 : 12)
        font.weight: Font.DemiBold
    }

    Rectangle {
        id: fieldSurface
        anchors.top: labelText.bottom
        anchors.topMargin: root.dense ? 6 : AppTheme.controlSpacing
        width: root.width
        height: root.fieldHeight
        radius: root.dense ? 5 : AppTheme.cornerRadius
        color: DK.Theme.inputBackground
        border.width: input.activeFocus ? 1.5 : 1
        border.color: input.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong

        Flickable {
            id: textScroll
            anchors.fill: parent
            anchors.margins: 1
            clip: true
            contentWidth: width
            contentHeight: input.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool contentOverflows: contentHeight > height
            interactive: contentOverflows

            T.ScrollBar.vertical: DK.ScrollBar {
                id: verticalScrollBar
                parent: textScroll
                x: textScroll.width - width
                height: textScroll.height
                policy: textScroll.contentOverflows ? T.ScrollBar.AsNeeded : T.ScrollBar.AlwaysOff
            }
            T.ScrollBar.horizontal: DK.ScrollBar {
                policy: T.ScrollBar.AlwaysOff
            }

            DK.TextArea {
                id: input
                resizable: true
                resizeHandleHost: fieldSurface
                minimumResizeHeight: root.minimumMultilineHeight
                maximumResizeHeight: root.maximumMultilineHeight
                onResizeRequested: height => root.fieldHeight = height
                width: textScroll.width - verticalScrollBar.width - 4
                implicitHeight: Math.max(textScroll.height,
                                         contentHeight + topPadding + bottomPadding)
                text: root.value
                placeholderText: root.placeholder
                color: DK.Theme.text
                placeholderTextColor: DK.Theme.dim
                font.pixelSize: DK.Theme.scaledFont(root.dense ? 11 : 13)
                wrapMode: TextEdit.Wrap
                verticalAlignment: TextEdit.AlignTop
                selectByMouse: true
                persistentSelection: true
                leftPadding: root.dense ? 9 : AppTheme.controlSpacing
                rightPadding: root.dense ? 9 : AppTheme.controlSpacing
                topPadding: root.dense ? 8 : AppTheme.controlSpacing
                bottomPadding: root.dense ? 8 : AppTheme.controlSpacing
                background: Item {
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: input.leftPadding
                        anchors.rightMargin: input.rightPadding
                        anchors.topMargin: input.topPadding
                        text: input.placeholderText
                        color: DK.Theme.dim
                        font: input.font
                        visible: input.length === 0
                    }
                }
                onTextChanged: if (activeFocus)
                    root.edited(text)
            }
        }
    }
}
