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
        color: DK.Theme.muted
        font.pixelSize: DK.Theme.scaledFont(root.dense ? 11 : 12)
        font.weight: Font.DemiBold
    }

    Rectangle {
        anchors.top: labelText.bottom
        anchors.topMargin: root.dense ? 6 : AppTheme.controlSpacing
        width: root.width
        height: root.fieldHeight
        radius: root.dense ? 5 : AppTheme.cornerRadius
        color: DK.Theme.inputBackground
        border.width: input.activeFocus ? 1.5 : 1
        border.color: input.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong

        T.TextField {
            id: input
            anchors.fill: parent
            text: root.value
            placeholderText: root.placeholder
            color: DK.Theme.text
            placeholderTextColor: DK.Theme.dim
            font.pixelSize: DK.Theme.scaledFont(root.dense ? 11 : 13)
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
