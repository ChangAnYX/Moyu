import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "projectPage"
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.pageMargin
        spacing: Appearance.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Appearance.pageHeaderHeight
            ColumnLayout {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                spacing: Appearance.pageHeaderSpacing
                Text {
                    text: "WORKFLOW / 01"
                    color: Appearance.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "项目"
                    color: Appearance.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "为故事建立清晰、可持续的创作基底。"
                    color: Appearance.muted
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
            }
            ProjectMenuTrigger {
                Layout.alignment: Qt.AlignBottom
            }
            QButton {
                Layout.alignment: Qt.AlignBottom
                text: "+ 新建项目"
                compact: true
                onClicked: AppController.requestForm("project", "")
            }
            QButton {
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                text: "继续写作 →"
                primary: true
                onClicked: AppController.continueWriting()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 170
            Layout.minimumHeight: 170
            spacing: Appearance.sectionSpacing
            QPanel {
                Layout.fillWidth: true
                Layout.minimumWidth: 260
                Layout.preferredWidth: (root.width - 2 * Appearance.pageMargin) * 0.64
                Layout.preferredHeight: 170
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Appearance.selection
                    }
                    GradientStop {
                        position: 1
                        color: Appearance.panel
                    }
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.controlSpacing
                    RowLayout {
                        spacing: 8
                        Text {
                            text: "CURRENT PROJECT"
                            color: Appearance.accentText
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.2
                        }
                        Rectangle {
                            radius: Appearance.badgeRadius
                            color: Appearance.successSurface
                            Layout.preferredHeight: 23
                            Layout.preferredWidth: statusText.implicitWidth + 18
                            Text {
                                id: statusText
                                anchors.centerIn: parent
                                text: "创作中"
                                color: Appearance.mint
                                font.pixelSize: 10
                            }
                        }
                    }
                    Text {
                        text: AppController.projectTitle
                        color: Appearance.text
                        font.pixelSize: 26
                        font.bold: true
                    }
                    Text {
                        text: AppController.projectSynopsis
                        color: Appearance.muted
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    RowLayout {
                        spacing: 8
                        Repeater {
                            model: [AppController.projectGenre, AppController.projectPov]
                            delegate: Rectangle {
                                required property string modelData
                                width: tagText.implicitWidth + 18
                                height: 25
                                radius: Appearance.badgeRadius
                                color: Appearance.selection
                                border.color: Appearance.selectionBorder
                                Text {
                                    id: tagText
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: Appearance.text
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }
            GridLayout {
                columns: 2
                columnSpacing: Appearance.controlSpacing
                rowSpacing: Appearance.controlSpacing
                Layout.preferredWidth: Math.min(300, Math.max(220,
                                          (root.width - 2 * Appearance.pageMargin) * 0.32))
                Layout.minimumWidth: 220
                Layout.maximumWidth: 310
                Repeater {
                    model: [
                        {
                            label: "正文累计",
                            value: AppController.totalWords.toLocaleString(),
                            unit: "字",
                            icon: "✎",
                            tone: Appearance.blue
                        },
                        {
                            label: "章节大纲",
                            value: AppController.chapterCount,
                            unit: "章",
                            icon: "▤",
                            tone: Appearance.mint
                        },
                        {
                            label: "人物档案",
                            value: AppController.characterCount,
                            unit: "人",
                            icon: "◉",
                            tone: Appearance.violet
                        },
                        {
                            label: "世界设定",
                            value: AppController.loreCount,
                            unit: "条",
                            icon: "⌘",
                            tone: Appearance.amber
                        }
                    ]
                    delegate: QPanel {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.minimumHeight: 80
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Appearance.panelPadding
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.label
                                    color: Appearance.muted
                                    font.pixelSize: 10
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                }
                                Text {
                                    text: modelData.icon
                                    color: modelData.tone
                                    font.pixelSize: 14
                                }
                            }
                            Item {
                                Layout.fillHeight: true
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.value
                                    color: Appearance.text
                                    font.pixelSize: 23
                                    Layout.fillWidth: true
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.unit
                                    color: Appearance.dim
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }
        }
        QPanel {
            Layout.fillWidth: true
            Layout.fillHeight: true
            QScrollView {
                anchors.fill: parent
                contentWidth: availableWidth
                ColumnLayout {
                    id: projectForm
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: "作品基础信息"
                                color: Appearance.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: "字段修改将即时更新到当前项目的内存数据。"
                                color: Appearance.dim
                                font.pixelSize: 10
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "当前会话暂存"
                            color: Appearance.mint
                            font.pixelSize: 10
                        }
                    }
                    GridLayout {
                        columns: 2
                        columnSpacing: Appearance.sectionSpacing
                        rowSpacing: Appearance.sectionSpacing
                        Layout.fillWidth: true
                        QField {
                            Layout.fillWidth: true
                            label: "书名"
                            value: AppController.projectTitle
                            placeholder: "例如：星海遗孤"
                            onEdited: AppController.setProjectField("title", text)
                        }
                        QField {
                            Layout.fillWidth: true
                            label: "类型"
                            value: AppController.projectGenre
                            placeholder: "例如：科幻悬疑"
                            onEdited: AppController.setProjectField("genre", text)
                        }
                        QField {
                            Layout.fillWidth: true
                            label: "题材 / 核心议题"
                            value: AppController.projectTheme
                            placeholder: "故事想讨论什么？"
                            onEdited: AppController.setProjectField("theme", text)
                        }
                        QField {
                            Layout.fillWidth: true
                            label: "叙事视角"
                            value: AppController.projectPov
                            placeholder: "人称、视角与信息边界"
                            onEdited: AppController.setProjectField("pov", text)
                        }
                        QField {
                            Layout.fillWidth: true
                            label: "默认文风"
                            value: AppController.projectStyle
                            placeholder: "节奏、句式、意象与表达习惯"
                            multiline: true
                            fieldHeight: 72
                            onEdited: AppController.setProjectField("style", text)
                        }
                        QField {
                            Layout.fillWidth: true
                            label: "作品简介"
                            value: AppController.projectSynopsis
                            placeholder: "一句话梗概或完整简介"
                            multiline: true
                            fieldHeight: 72
                            onEdited: AppController.setProjectField("synopsis", text)
                        }
                        QField {
                            Layout.columnSpan: 2
                            Layout.fillWidth: true
                            label: "AI 创作规则"
                            value: AppController.projectRules
                            placeholder: "AI 仅提供候选；重要设定不得擅自改写"
                            multiline: true
                            fieldHeight: 72
                            onEdited: AppController.setProjectField("rules", text)
                        }
                    }
                }
            }
        }
    }
}
