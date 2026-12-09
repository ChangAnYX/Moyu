import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import DesignKit as DK
import MoyuApp

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimSoft
    id: root
    objectName: "appearanceDialog"
    parent: QQC.Overlay.overlay
    width: Math.min(460, parent ? parent.width - 32 : 460)
    height: Math.min(560, parent ? parent.height - 32 : 560)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true

    contentItem: ColumnLayout {
        spacing: AppTheme.spacingMd

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: qsTr("外观设置")
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeTitle2
                font.bold: true
            }
            CompactButton { text: qsTr("完成"); onClicked: root.close() }
        }

        Text { text: qsTr("面板圆角"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody }
        QQC.TextField {
            objectName: "appearancePanelRadius"
            Layout.fillWidth: true
            implicitHeight: 36
            text: String(AppTheme.panelRadius)
            color: AppTheme.textPrimary
            font.pixelSize: AppTheme.fontSizeBody
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 32 }
            onEditingFinished: {
                if (acceptableInput)
                    AppTheme.setDesignMetric("panelRadius", Number(text))
                else
                    text = String(AppTheme.panelRadius)
            }
            background: Rectangle {
                color: AppTheme.surfaceContainer
                border.color: parent.activeFocus ? AppTheme.accent : AppTheme.outline
                radius: AppTheme.controlRadius
            }
        }

        Text { text: qsTr("小控件圆角"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody }
        QQC.TextField {
            objectName: "appearanceControlRadius"
            Layout.fillWidth: true
            implicitHeight: 36
            text: String(AppTheme.controlRadius)
            color: AppTheme.textPrimary
            font.pixelSize: AppTheme.fontSizeBody
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 32 }
            onEditingFinished: {
                if (acceptableInput)
                    AppTheme.setDesignMetric("controlRadius", Number(text))
                else
                    text = String(AppTheme.controlRadius)
            }
            background: Rectangle {
                color: AppTheme.surfaceContainer
                border.color: parent.activeFocus ? AppTheme.accent : AppTheme.outline
                radius: AppTheme.controlRadius
            }
        }

        Text { text: qsTr("配色主题"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody }
        DK.ComboBox {
            id: themePicker
            objectName: "appearanceThemePicker"
            Layout.fillWidth: true
            model: ["深色", "浅色"]
            currentIndex: AppTheme.themeId === "light" ? 1 : 0
            onActivated: index => AppTheme.setThemeId(index === 1 ? "light" : "dark")
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        Text {
            text: qsTr("自定义配色（#RRGGBB）")
            color: AppTheme.textSecondary
            font.pixelSize: AppTheme.fontSizeBody
        }
        Repeater {
            model: [
                { scope: "designKit", key: "accentSurface", label: "强调色" },
                { scope: "app", key: "surface", label: "背景" },
                { scope: "designKit", key: "neutralText", label: "文字" },
                { scope: "app", key: "surfaceContainerHigh", label: "事件卡片" }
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
            CompactButton {
                text: qsTr("重置自定义颜色")
                onClicked: AppTheme.resetColors()
            }
        }
        Text {
            Layout.fillWidth: true
            text: qsTr("主题文件：") + AppTheme.filePath
            color: AppTheme.textTertiary
            font.pixelSize: AppTheme.fontSizeCaption
            elide: Text.ElideMiddle
        }
        Text {
            Layout.fillWidth: true
            visible: AppTheme.error.length > 0
            text: AppTheme.error
            color: AppTheme.errorColor
            font.pixelSize: AppTheme.fontSizeCaption
            wrapMode: Text.Wrap
        }
    }
}

