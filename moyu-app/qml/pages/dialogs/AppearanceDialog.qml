import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import DesignKit as DK
import MoyuApp
DK.Popup {
    id: root
    objectName: "appearanceDialog"
    parent: QQC.Overlay.overlay
    width: Math.min(460, parent ? parent.width - 32 : 460)
    height: Math.min(520, parent ? parent.height - 32 : 520)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true

    contentItem: ColumnLayout {
        spacing: AppTheme.sectionSpacing

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: qsTr("外观设置")
                color: DK.Theme.text
                font.pixelSize: 17
                font.bold: true
            }
            DK.Button { text: qsTr("完成"); compact: true; onClicked: root.close() }
        }

        Text { text: qsTr("圆角大小"); color: DK.Theme.muted; font.pixelSize: 12 }
        QQC.TextField {
            objectName: "appearanceCornerRadius"
            Layout.fillWidth: true
            implicitHeight: 36
            text: String(AppTheme.cornerRadius)
            color: DK.Theme.text
            font.pixelSize: DK.Theme.scaledFont(12)
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 32 }
            onEditingFinished: {
                if (acceptableInput)
                    AppTheme.setCornerRadius(Number(text))
                else
                    text = String(AppTheme.cornerRadius)
            }
            background: Rectangle {
                color: DK.Theme.inputBackground
                border.color: parent.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong
                radius: AppTheme.cornerRadius
            }
        }

        Text { text: qsTr("配色主题"); color: DK.Theme.muted; font.pixelSize: 12 }
        DK.ComboBox {
            id: themePicker
            objectName: "appearanceThemePicker"
            Layout.fillWidth: true
            model: ["深色", "浅色"]
            currentIndex: AppTheme.themeId === "light" ? 1 : 0
            onActivated: index => AppTheme.setThemeId(index === 1 ? "light" : "dark")
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: DK.Theme.border }
        Text {
            text: qsTr("自定义配色（#RRGGBB）")
            color: DK.Theme.muted
            font.pixelSize: 12
        }
        Repeater {
            model: [
                { scope: "designKit", key: "blue", label: "强调色" },
                { scope: "designKit", key: "background", label: "背景" },
                { scope: "designKit", key: "text", label: "文字" },
                { scope: "app", key: "timelineEventSurface", label: "事件卡片" }
            ]
            delegate: ColorField {
                id: colorRow
                required property var modelData
                Layout.fillWidth: true
                label: modelData.label
                value: String(modelData.scope === "app" ? AppTheme[modelData.key]
                                                    : DK.Theme[modelData.key])
                inputObjectName: "appearanceColorInput-" + modelData.key
                onColorCommitted: color => {
                    if (modelData.scope === "app")
                        AppTheme.setAppColor(modelData.key, color)
                    else
                        AppTheme.setDesignColor(modelData.key, color)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            DK.Button {
                text: qsTr("重置自定义颜色")
                compact: true
                onClicked: AppTheme.resetColors()
            }
        }
        Text {
            Layout.fillWidth: true
            text: qsTr("主题文件：") + AppTheme.filePath
            color: DK.Theme.dim
            font.pixelSize: 10
            elide: Text.ElideMiddle
        }
        Text {
            Layout.fillWidth: true
            visible: AppTheme.error.length > 0
            text: AppTheme.error
            color: AppTheme.dangerText
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }
}

