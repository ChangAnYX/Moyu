import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import MoyuApp

Item {
    id: root
    required property var setting
    readonly property string editor: setting.editor
    readonly property var currentValue: setting.value
    readonly property bool hasOverride: currentValue !== null && currentValue !== undefined
    property string editError: ""
    implicitHeight: row.implicitHeight + (errorText.visible ? errorText.implicitHeight + 4 : 0) + 24

    function submit(candidate) {
        const result = ParamController.setValue(setting.module, setting.name, candidate)
        editError = result.code === 200 ? "" : result.message
        return result.code === 200
    }

    function displayValue() {
        return hasOverride ? String(currentValue) : ""
    }

    onCurrentValueChanged: {
        if (!input.activeFocus) input.text = displayValue()
    }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 10
        spacing: AppTheme.spacingSm

        Column {
            Layout.fillWidth: true
            Layout.minimumWidth: 100
            spacing: 2
            Text {
                width: parent.width
                text: root.setting.label
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeBody
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: root.setting.module.startsWith("theme.")
                      ? qsTr("未设置时跟随当前深色或浅色主题")
                      : root.setting.module + "." + root.setting.name
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
                elide: Text.ElideMiddle
            }
        }

        QQC.Switch {
            visible: root.editor === "boolean"
            checked: root.currentValue === true
            onToggled: root.submit(checked)
        }

        QQC.ComboBox {
            visible: root.editor === "choice"
            Layout.preferredWidth: Math.min(190, Math.max(125, root.width * 0.22))
            model: root.setting.options || []
            currentIndex: root.setting.options ? root.setting.options.indexOf(root.currentValue) : -1
            onActivated: index => root.submit(root.setting.options[index])
        }

        QQC.TextField {
            id: input
            visible: ["text", "number", "color", "filePath", "directoryPath"].includes(root.editor)
            Layout.preferredWidth: Math.min(190, Math.max(110, root.width * 0.22))
            text: root.displayValue()
            placeholderText: !root.hasOverride
                             ? (root.setting.module.startsWith("theme.")
                                ? qsTr("跟随当前主题") : qsTr("使用默认值")) : ""
            color: AppTheme.textPrimary
            font.pixelSize: AppTheme.fontSizeBody
            selectByMouse: true
            onEditingFinished: {
                if (root.editor === "number") {
                    const number = Number(text)
                    if (!text.trim() || !Number.isFinite(number)) {
                        root.editError = qsTr("请输入有效数字")
                        text = root.displayValue()
                        return
                    }
                    if (!root.submit(number)) text = root.displayValue()
                } else if (!root.submit(text)) {
                    text = root.displayValue()
                }
            }
        }

        Rectangle {
            visible: root.editor === "color"
            implicitWidth: 23
            implicitHeight: 23
            radius: AppTheme.controlRadius
            color: root.currentValue || AppTheme.surface
            border.color: AppTheme.outline
        }

        QQC.Button {
            visible: root.editor === "color" || root.editor === "filePath"
                     || root.editor === "directoryPath"
            text: root.editor === "color" ? qsTr("选色") : qsTr("浏览")
            onClicked: {
                if (root.editor === "color") colorPicker.open()
                else if (root.editor === "filePath") filePicker.open()
                else folderPicker.open()
            }
        }

        QQC.Button {
            text: qsTr("重置")
            flat: true
            onClicked: {
                const result = ParamController.resetValue(root.setting.module, root.setting.name)
                root.editError = result.code === 200 ? "" : result.message
            }
        }
    }

    Text {
        id: errorText
        anchors.left: row.left
        anchors.right: row.right
        anchors.top: row.bottom
        visible: root.editError.length > 0
        text: root.editError
        color: AppTheme.errorColor
        wrapMode: Text.Wrap
        font.pixelSize: AppTheme.fontSizeCaption
    }

    Dialogs.ColorDialog {
        id: colorPicker
        title: qsTr("选择颜色")
        selectedColor: root.currentValue || "#000000"
        onVisibleChanged: {
            if (visible) selectedColor = root.currentValue || "#000000"
        }
        onAccepted: {
            const color = selectedColor
            const hex = channel => Math.round(channel * 255).toString(16).padStart(2, "0")
            const alpha = color.a < 1 ? hex(color.a) : ""
            root.submit("#" + alpha + hex(color.r) + hex(color.g) + hex(color.b))
        }
    }

    Dialogs.FileDialog {
        id: filePicker
        title: qsTr("选择文件")
        fileMode: Dialogs.FileDialog.OpenFile
        onAccepted: root.submit(ParamController.localPath(selectedFile))
    }

    Dialogs.FolderDialog {
        id: folderPicker
        title: qsTr("选择目录")
        onAccepted: root.submit(ParamController.localPath(selectedFolder))
    }
}
