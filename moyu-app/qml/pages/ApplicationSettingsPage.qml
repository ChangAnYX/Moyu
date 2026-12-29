import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp

Rectangle {
    id: root
    objectName: "applicationSettingsPage"
    color: AppTheme.surface

    readonly property var rows: ParamController.settings
    readonly property var categories: {
        const seen = {}
        const result = []
        for (const row of rows) {
            const id = row.module.split(".")[0]
            if (seen[id]) continue
            seen[id] = true
            result.push({ id: id, title: categoryTitle(id) })
        }
        result.push({ id: "ai", title: qsTr("AI 服务") })
        return result
    }
    property string selectedCategory: categories.length ? categories[0].id : ""
    onCategoriesChanged: {
        if (!categories.some(category => category.id === selectedCategory))
            selectedCategory = categories.length ? categories[0].id : ""
    }
    readonly property var sections: {
        const result = []
        const byModule = {}
        for (const row of rows) {
            if (selectedCategory === "ai" || row.module.split(".")[0] !== selectedCategory) continue
            if (byModule[row.module] === undefined) {
                byModule[row.module] = result.length
                result.push({ module: row.module, title: sectionTitle(row.module), rows: [] })
            }
            result[byModule[row.module]].rows.push(row)
        }
        return result
    }

    function categoryTitle(id) {
        return id === "theme" ? qsTr("界面") : id
    }

    function sectionTitle(module) {
        if (module === "theme") return qsTr("配色主题")
        if (module === "theme.designKit.colors") return qsTr("控件颜色")
        if (module === "theme.designKit.metrics") return qsTr("控件尺寸与动效")
        if (module === "theme.app.colors") return qsTr("界面颜色")
        if (module === "theme.app.metrics") return qsTr("界面尺寸与排版")
        return module === selectedCategory ? qsTr("常规") : module.substring(selectedCategory.length + 1)
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: Math.min(210, Math.max(164, root.width * 0.17))
            Layout.fillHeight: true
            color: AppTheme.surfaceContainerLowest

            QQC.ScrollView {
                id: navigation
                anchors.fill: parent
                anchors.topMargin: AppTheme.spacingXl
                anchors.leftMargin: AppTheme.spacingSm
                anchors.rightMargin: AppTheme.spacingSm
                clip: true
                contentWidth: availableWidth

                Column {
                    width: navigation.availableWidth
                    spacing: AppTheme.spacingXs

                    Repeater {
                        model: root.categories
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 42
                            radius: AppTheme.radiusSm
                            color: root.selectedCategory === modelData.id
                                   ? AppTheme.accentContainer : AppTheme.transparent

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: AppTheme.spacingMd
                                spacing: AppTheme.spacingMd
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.title.charAt(0)
                                    color: root.selectedCategory === modelData.id
                                           ? AppTheme.accent : AppTheme.textSecondary
                                    font.bold: true
                                    font.pixelSize: AppTheme.fontSizeBody
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.title
                                    color: AppTheme.textPrimary
                                    font.pixelSize: AppTheme.fontSizeBody
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedCategory = modelData.id
                                    contentScroll.contentItem.contentY = 0
                                }
                            }
                        }
                    }
                }
            }
        }

        QQC.ScrollView {
            id: contentScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            AiServicesPane {
                visible: root.selectedCategory === "ai"
                width: contentScroll.availableWidth - 2 * x
                height: contentScroll.availableHeight
            }
            Column {
                visible: root.selectedCategory !== "ai"
                width: contentScroll.availableWidth - 2 * x
                x: Math.min(36, Math.max(18, root.width * 0.035))
                y: AppTheme.spacingXl
                spacing: AppTheme.spacingXl

                Text {
                    width: parent.width
                    text: root.categoryTitle(root.selectedCategory)
                    visible: root.selectedCategory.length > 0
                    color: AppTheme.textPrimary
                    font.bold: true
                    font.pixelSize: AppTheme.fontSizeHeadline
                }

                Text {
                    width: parent.width
                    visible: root.categories.length === 0
                    text: qsTr("暂无可修改的应用设置")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBody
                }

                Repeater {
                    model: root.sections
                    delegate: Column {
                        required property var modelData
                        width: parent.width
                        spacing: AppTheme.spacingMd

                        Row {
                            spacing: AppTheme.spacingSm
                            Rectangle {
                                width: 5
                                height: 18
                                radius: 2
                                color: AppTheme.accent
                            }
                            Text {
                                text: modelData.title
                                color: AppTheme.textPrimary
                                font.bold: true
                                font.pixelSize: AppTheme.fontSizeBodyLarge
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: fieldsColumn.implicitHeight
                            radius: AppTheme.panelRadius
                            color: AppTheme.surfaceContainerHigh

                            Column {
                                id: fieldsColumn
                                readonly property int rowCount: modelData.rows.length
                                width: parent.width
                                Repeater {
                                    model: modelData.rows
                                    delegate: Column {
                                        required property int index
                                        required property var modelData
                                        width: parent.width
                                        SettingField {
                                            width: parent.width
                                            setting: modelData
                                        }
                                        Rectangle {
                                            width: parent.width - 36
                                            x: 18
                                            height: 1
                                            visible: index < fieldsColumn.rowCount - 1
                                            color: AppTheme.outlineVariant
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    visible: ParamController.error.length > 0
                    text: ParamController.error
                    color: AppTheme.errorColor
                    wrapMode: Text.Wrap
                    font.pixelSize: AppTheme.fontSizeCaption
                }
                Item { width: 1; height: AppTheme.spacingXl }
            }
        }
    }
}
