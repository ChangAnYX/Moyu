import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "projectPage"
    signal personProgressionRequested(string id)
    clip: true
    property int viewIndex: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: DK.Theme.pageMargin
        spacing: DK.Theme.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: DK.Theme.pageHeaderHeight
            DK.PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: "WORKFLOW / 01"
                title: "项目"
                description: root.viewIndex === 0 ? "作品信息与创作进展都在这里。"
                             : AppController.projectTitle + " · 看板直接读取已有创作数据，无需另建情节线。"
            }
            Item {
                Layout.fillWidth: true
            }

            DK.Button {
                visible: root.viewIndex === 0
                Layout.alignment: Qt.AlignBottom
                text: "+ 新建项目"
                onClicked: AppController.requestForm("project", "")
            }
            DK.Button {
                visible: root.viewIndex === 0
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                text: "继续写作 →"
                primary: true
                onClicked: AppController.continueWriting()
            }
            DK.Button {
                visible: root.viewIndex === 1
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                text: "查看大纲 →"
                onClicked: AppController.module = "outline"
            }
        }
        DK.UnderlineTabBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            model: ["项目概览", "数据看板"]
            currentIndex: root.viewIndex
            onActivated: index => root.viewIndex = index
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                z: -1
                color: DK.Theme.border
            }
        }

        RowLayout {
            visible: root.viewIndex === 0
            Layout.fillWidth: true
            Layout.preferredHeight: 170
            Layout.minimumHeight: 170
            spacing: DK.Theme.sectionSpacing
            DK.Panel {
                Layout.fillWidth: true
                Layout.minimumWidth: 260
                Layout.preferredWidth: (root.width - 2 * DK.Theme.pageMargin) * 0.64
                Layout.preferredHeight: 170
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: DK.Theme.selection
                    }
                    GradientStop {
                        position: 1
                        color: DK.Theme.panel
                    }
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: DK.Theme.panelPadding
                    spacing: DK.Theme.controlSpacing
                    RowLayout {
                        spacing: 8
                        Text {
                            text: "CURRENT PROJECT"
                            color: DK.Theme.accentText
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.2
                        }
                        Rectangle {
                            radius: DK.Theme.badgeRadius
                            color: DK.Theme.successSurface
                            Layout.preferredHeight: 23
                            Layout.preferredWidth: statusText.implicitWidth + 18
                            Text {
                                id: statusText
                                anchors.centerIn: parent
                                text: "创作中"
                                color: DK.Theme.mint
                                font.pixelSize: 10
                            }
                        }
                    }
                    Text {
                        text: AppController.projectTitle
                        color: DK.Theme.text
                        font.pixelSize: 26
                        font.bold: true
                    }
                    Text {
                        text: AppController.projectSynopsis
                        color: DK.Theme.muted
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
                            delegate: DK.Badge {
                                required property string modelData
                                height: 25
                                text: modelData
                                surfaceColor: DK.Theme.selection
                                outlineColor: DK.Theme.selectionBorder
                                textColor: DK.Theme.text
                            }
                        }
                    }
                }
            }
            GridLayout {
                columns: 2
                columnSpacing: DK.Theme.controlSpacing
                rowSpacing: DK.Theme.controlSpacing
                Layout.preferredWidth: Math.min(300, Math.max(220,
                                          (root.width - 2 * DK.Theme.pageMargin) * 0.32))
                Layout.minimumWidth: 220
                Layout.maximumWidth: 310
                Repeater {
                    model: [
                        {
                            label: "正文累计",
                            value: AppController.totalWords.toLocaleString(),
                            unit: "字",
                            icon: "✎",
                            tone: DK.Theme.blue
                        },
                        {
                            label: "章节大纲",
                            value: AppController.chapterCount,
                            unit: "章",
                            icon: "▤",
                            tone: DK.Theme.mint
                        },
                        {
                            label: "人物档案",
                            value: AppController.characterCount,
                            unit: "人",
                            icon: "◉",
                            tone: DK.Theme.violet
                        },
                        {
                            label: "世界设定",
                            value: AppController.loreCount,
                            unit: "条",
                            icon: "⌘",
                            tone: DK.Theme.amber
                        }
                    ]
                    delegate: DK.Panel {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.minimumHeight: 80
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: DK.Theme.panelPadding
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.label
                                    color: DK.Theme.muted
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
                                    color: DK.Theme.text
                                    font.pixelSize: 23
                                    Layout.fillWidth: true
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.unit
                                    color: DK.Theme.dim
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }
        }
        DK.Panel {
            visible: root.viewIndex === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            DK.ScrollView {
                anchors.fill: parent
                contentWidth: availableWidth
                ColumnLayout {
                    id: projectForm
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: DK.Theme.panelPadding
                    spacing: DK.Theme.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: "作品基础信息"
                                color: DK.Theme.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: "字段修改将即时更新到当前项目的内存数据。"
                                color: DK.Theme.dim
                                font.pixelSize: 10
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "当前会话暂存"
                            color: DK.Theme.mint
                            font.pixelSize: 10
                        }
                    }
                    GridLayout {
                        columns: 2
                        columnSpacing: DK.Theme.sectionSpacing
                        rowSpacing: DK.Theme.sectionSpacing
                        Layout.fillWidth: true
                        DK.Field {
                            Layout.fillWidth: true
                            label: "书名"
                            value: AppController.projectTitle
                            placeholder: "例如：星海遗孤"
                            onEdited: AppController.setProjectField("title", text)
                        }
                        DK.Field {
                            Layout.fillWidth: true
                            label: "类型"
                            value: AppController.projectGenre
                            placeholder: "例如：科幻悬疑"
                            onEdited: AppController.setProjectField("genre", text)
                        }
                        DK.Field {
                            Layout.fillWidth: true
                            label: "题材 / 核心议题"
                            value: AppController.projectTheme
                            placeholder: "故事想讨论什么？"
                            onEdited: AppController.setProjectField("theme", text)
                        }
                        DK.Field {
                            Layout.fillWidth: true
                            label: "叙事视角"
                            value: AppController.projectPov
                            placeholder: "人称、视角与信息边界"
                            onEdited: AppController.setProjectField("pov", text)
                        }
                        DK.Field {
                            Layout.fillWidth: true
                            label: "默认文风"
                            value: AppController.projectStyle
                            placeholder: "节奏、句式、意象与表达习惯"
                            multiline: true
                            fieldHeight: 72
                            onEdited: AppController.setProjectField("style", text)
                        }
                        DK.Field {
                            Layout.fillWidth: true
                            label: "作品简介"
                            value: AppController.projectSynopsis
                            placeholder: "一句话梗概或完整简介"
                            multiline: true
                            fieldHeight: 72
                            onEdited: AppController.setProjectField("synopsis", text)
                        }
                        DK.Field {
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
        ProjectDashboard {
            visible: root.viewIndex === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            onPersonProgressionRequested: id => root.personProgressionRequested(id)
        }
    }
}

