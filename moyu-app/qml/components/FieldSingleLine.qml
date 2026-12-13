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
    property int fieldHeight: 36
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
        anchors.top: labelText.bottom
        anchors.topMargin: AppTheme.spacingSm
        width: root.width
        height: root.fieldHeight
        radius: AppTheme.controlRadius
        color: AppTheme.surfaceContainer
        border.width: input.activeFocus  ? AppTheme.focusBorderWidth : AppTheme.controlBorderWidth
        border.color: input.activeFocus ? AppTheme.accent : AppTheme.outline

        T.TextField {
            id: input
            anchors.fill: parent
            placeholderText: root.placeholder
            color: AppTheme.textPrimary
            placeholderTextColor: AppTheme.textTertiary
            font.pixelSize: root.dense ? AppTheme.fontSizeBodySmall : AppTheme.fontSizeTitle4
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            leftPadding: AppTheme.spacingSm
            rightPadding: AppTheme.spacingSm
            background: Item {}
            onTextChanged: if (activeFocus && !root.synchronizingValue)
                root.edited(text)
        }
    }
}
