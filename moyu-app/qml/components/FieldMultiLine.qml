import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import DesignKit as DK

Item {
    id: root

    Layout.alignment: Qt.AlignTop
    implicitWidth: AppTheme.spacingNone
    property string label: ""
    property string value: ""
    property alias currentText: input.text
    property string placeholder: ""
    property bool dense: false
    property int minimumMultilineHeight: 72
    property int maximumMultilineHeight: 425
    property int fieldHeight: 80
    property bool synchronizingValue: false

    signal edited(string text)
    function synchronizeValue() {
        if (input.text === value) return
        synchronizingValue = true
        input.text = value
        synchronizingValue = false
    }
    onValueChanged: synchronizeValue()
    Component.onCompleted: synchronizeValue()

    implicitHeight: labelText.implicitHeight + AppTheme.spacingSm + fieldHeight

    Text {
        id: labelText
        anchors.top: parent.top
        text: root.label
        color: AppTheme.textSecondary
        font.pixelSize: root.dense ? AppTheme.fontSizeBodySmall : AppTheme.fontSizeBody
        font.weight: Font.DemiBold
    }

    Rectangle {
        id: fieldSurface
        anchors.top: labelText.bottom
        anchors.topMargin: AppTheme.spacingSm
        width: root.width
        height: root.fieldHeight
        radius: AppTheme.controlRadius
        color: !input.enabled ? DK.Theme.neutralDisabled
               : input.activeFocus ? AppTheme.surfaceContainer
               : fieldHover.hovered ? DK.Theme.neutralHover
               : AppTheme.surfaceContainer
        border.width: input.activeFocus  ? AppTheme.focusBorderWidth : AppTheme.controlBorderWidth
        border.color: input.activeFocus ? AppTheme.accent : AppTheme.outline

        HoverHandler {
            id: fieldHover
        }

        Flickable {
            id: textScroll
            anchors.fill: parent
            anchors.margins: AppTheme.spacingXs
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
                width: textScroll.width - verticalScrollBar.width - AppTheme.spacingXs
                implicitHeight: Math.max(textScroll.height,
                                         contentHeight + topPadding + bottomPadding)
                placeholderText: root.placeholder
                color: AppTheme.textPrimary
                placeholderTextColor: AppTheme.textTertiary
                font.pixelSize: root.dense ? AppTheme.fontSizeBodySmall : AppTheme.fontSizeTitle4
                wrapMode: TextEdit.Wrap
                verticalAlignment: TextEdit.AlignTop
                selectByMouse: true
                persistentSelection: true
                leftPadding: AppTheme.spacingSm
                rightPadding: AppTheme.spacingSm
                topPadding: AppTheme.spacingSm
                bottomPadding: AppTheme.spacingSm
                background: Item {
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: input.leftPadding
                        anchors.rightMargin: input.rightPadding
                        anchors.topMargin: input.topPadding
                        text: input.placeholderText
                        color: AppTheme.textTertiary
                        font: input.font
                        visible: input.length === 0
                    }
                }
                onTextChanged: if (activeFocus && !root.synchronizingValue)
                    root.edited(text)
            }
        }
    }
}
