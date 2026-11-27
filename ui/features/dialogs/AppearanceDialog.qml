import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu.Design

QPopup {
    id: root
    objectName: "appearanceDialog"
    parent: T.Overlay.overlay
    width: Math.min(460, parent ? parent.width - 32 : 460)
    height: Math.min(520, parent ? parent.height - 32 : 520)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true

    contentItem: ColumnLayout {
        spacing: Appearance.sectionSpacing

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "外观设置"
                color: Appearance.text
                font.pixelSize: 17
                font.bold: true
            }
            QButton { text: "完成"; compact: true; onClicked: root.close() }
        }

        Text { text: "组件样式"; color: Appearance.muted; font.pixelSize: 12 }
        QComboBox {
            id: stylePicker
            objectName: "appearanceStylePicker"
            Layout.fillWidth: true
            model: ["柔和", "利落"]
            currentIndex: Appearance.styleId === "sharp" ? 1 : 0
            onActivated: Appearance.styleId = currentIndex === 1 ? "sharp" : "soft"
        }

        Text { text: "配色主题"; color: Appearance.muted; font.pixelSize: 12 }
        QComboBox {
            id: themePicker
            objectName: "appearanceThemePicker"
            Layout.fillWidth: true
            model: ["深色", "浅色", "自定义"]
            currentIndex: Appearance.themeId === "light" ? 1
                        : Appearance.themeId === "custom" ? 2 : 0
            onActivated: Appearance.themeId = currentIndex === 1 ? "light"
                                            : currentIndex === 2 ? "custom" : "dark"
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
        Text {
            text: "自定义配色（#RRGGBB）"
            color: Appearance.muted
            font.pixelSize: 12
        }
        Repeater {
            model: [
                { key: "blue", label: "强调色", fallback: "#53a6ff" },
                { key: "background", label: "背景", fallback: "#1b1e23" },
                { key: "panel", label: "面板", fallback: "#262b32" },
                { key: "text", label: "文字", fallback: "#edf2f7" }
            ]
            delegate: RowLayout {
                id: colorRow
                required property var modelData
                Layout.fillWidth: true
                Text {
                    Layout.preferredWidth: 72
                    text: colorRow.modelData.label
                    color: Appearance.muted
                    font.pixelSize: 12
                }
                Rectangle {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    radius: Appearance.controlRadius
                    color: Appearance.customColors[colorRow.modelData.key]
                           || colorRow.modelData.fallback
                    border.color: Appearance.borderStrong
                }
                QTextField {
                    id: colorInput
                    objectName: "appearanceColorInput-" + colorRow.modelData.key
                    Layout.fillWidth: true
                    text: Appearance.customColors[colorRow.modelData.key]
                          || colorRow.modelData.fallback
                    validator: RegularExpressionValidator { regularExpression: /^#[0-9A-Fa-f]{6}$/ }
                    onEditingFinished: {
                        if (Appearance.setCustomColor(colorRow.modelData.key, text))
                            Appearance.themeId = "custom"
                    }
                    Connections {
                        target: Appearance
                        function onCustomColorsChanged(): void {
                            colorInput.text = Appearance.customColors[colorRow.modelData.key]
                                              || colorRow.modelData.fallback
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            QButton {
                text: "重置自定义颜色"
                compact: true
                onClicked: Appearance.resetCustomColors()
            }
        }
    }
}
