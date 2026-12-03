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
    property int fieldHeight: 40
    signal edited(string text)

    implicitHeight: labelText.implicitHeight + (dense ? 6 : AppTheme.controlSpacing) + fieldHeight

    Text {
        id: labelText
        anchors.top: parent.top
        text: root.label
        color: AppTheme.muted
        font.pixelSize: AppTheme.scaledFont(root.dense ? 11 : 12)
        font.weight: Font.DemiBold
    }

    Rectangle {
        anchors.top: labelText.bottom
        anchors.topMargin: root.dense ? 6 : AppTheme.controlSpacing
        width: root.width
        height: root.fieldHeight
        radius: AppTheme.controlRadius
        color: AppTheme.inputBackground
        border.width: input.activeFocus ? 1.5 : 1
        border.color: input.activeFocus ? AppTheme.blue : AppTheme.borderStrong

        T.TextField {
            id: input
            anchors.fill: parent
            text: root.value
            placeholderText: root.placeholder
            color: AppTheme.text
            placeholderTextColor: AppTheme.dim
            font.pixelSize: AppTheme.scaledFont(root.dense ? 11 : 13)
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            leftPadding: root.dense ? 9 : AppTheme.controlSpacing
            rightPadding: root.dense ? 9 : AppTheme.controlSpacing
            background: Item {}
            onTextChanged: if (activeFocus)
                root.edited(text)
        }
    }
}
