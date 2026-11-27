import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "chapterPage"
    property var selectedChapter: AppController.chapterById(AppController.selectedChapterId)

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
                    text: "WORKFLOW / 04"
                    color: Appearance.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "章节"
                    color: Appearance.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "正文与章节大纲绑定；章节创建与排序在大纲中完成。"
                    color: Appearance.muted
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
            }
            ColumnLayout {
                spacing: 3
                Text { text: "AI 写作位置"; color: Appearance.dim; font.pixelSize: 10 }
                QComboBox {
                    objectName: "writingPositionPicker"
                    Layout.preferredWidth: 220
                    Layout.preferredHeight: 30
                    model: AppController.storyRevision >= 0 ? AppController.writingPositionOptions() : []
                    textRole: "title"
                    currentIndex: Math.max(0, AppController.writingPositionOptions().findIndex(
                        option => option.id === AppController.writingPosition))
                    onActivated: index => AppController.setWritingPosition(AppController.writingPositionOptions()[index].id)
                }
            }
            QButton {
                objectName: "outlineDrawerToggle"
                text: AppController.outlineDrawerVisible ? "收起大纲  ▴" : "本章大纲  ▾"
                onClicked: AppController.outlineDrawerVisible = !AppController.outlineDrawerVisible
                Layout.alignment: Qt.AlignBottom
            }
            QButton {
                text: "▷ 阅读"
                primary: true
                onClicked: AppController.requestReader(AppController.selectedChapterId)
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
            }
        }
        Item {
            id: editorArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            RowLayout {
                anchors.fill: parent
                spacing: Appearance.sectionSpacing
            QPanel {
                Layout.preferredWidth: root.width < 1320 ? 155 : 185
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "章节正文"
                            color: Appearance.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: AppController.chapterCount
                            color: Appearance.dim
                            font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: chapterList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: AppController.chapters()
                        clip: true
                        spacing: 3
                        delegate: Rectangle {
                            required property string itemId
                            required property string title
                            required property int number
                            width: chapterList.width
                            height: 52
                            radius: Appearance.controlRadius
                            color: itemId === AppController.selectedChapterId ? Appearance.blueWash : chapterMouse.containsMouse ? Appearance.panelRaised : "transparent"
                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                Text {
                                    text: "第 " + number + " 章"
                                    color: Appearance.dim
                                    font.pixelSize: 9
                                }
                                Text {
                                    text: title
                                    color: Appearance.text
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }
                            MouseArea {
                                id: chapterMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: AppController.selectedChapterId = itemId
                            }
                        }
                    }
                    Text {
                        text: "新增与排序请前往「大纲 → 章节大纲」"
                        color: Appearance.dim
                        font.pixelSize: 9
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }
            }
            QPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 13
                        spacing: 7
                        QTextField {
                            Layout.fillWidth: true
                            text: AppController.chapterTitle
                            onTextEdited: AppController.updateChapterField("title", text)
                            color: Appearance.text
                            font.pixelSize: 14
                            font.bold: true
                            background: Rectangle {
                                color: "transparent"
                            }
                        }
                        QButton {
                            objectName: "outlineDrawerClose"
                            text: "B"
                            compact: true
                            onClicked: AppController.notifyUser("段落加粗格式由编辑控件提供")
                        }
                        QButton {
                            text: "I"
                            compact: true
                            onClicked: AppController.notifyUser("斜体格式由编辑控件提供")
                        }
                        QButton {
                            text: "❝"
                            compact: true
                            onClicked: AppController.notifyUser("引用格式由编辑控件提供")
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Appearance.border
                    }
                    QTextArea {
                        id: bodyEditor
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 22
                        Layout.rightMargin: 22
                        Layout.topMargin: 16
                        Layout.bottomMargin: 10
                        text: AppController.chapterBody
                        color: Appearance.text
                        font.pixelSize: 15
                        font.family: "Microsoft YaHei"
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        persistentSelection: true
                        placeholderText: "从这里开始写正文…"
                        placeholderTextColor: Appearance.dim
                        background: Rectangle {
                            color: "transparent"
                        }
                        onTextChanged: AppController.updateChapterBody(text)
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 43
                        color: Appearance.sidebar
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 15
                            anchors.rightMargin: 15
                            Text {
                                text: AppController.currentChapterWords + " 字 · 当前会话暂存"
                                color: Appearance.dim
                                font.pixelSize: 10
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            QComboBox {
                                id: statusBox
                                model: ["草稿", "待审阅", "已定稿"]
                                currentIndex: Math.max(0, model.indexOf(AppController.chapterStatus))
                                onActivated: AppController.setChapterStatus(currentText)
                                implicitWidth: 115
                                implicitHeight: 30
                            }
                        }
                    }
                }
            }
            }
            Rectangle {
                visible: AppController.outlineDrawerVisible
                anchors.fill: parent
                color: Appearance.scrim
                z: 2
                MouseArea {
                    anchors.fill: parent
                    onClicked: AppController.outlineDrawerVisible = false
                }
            }
            QPanel {
                visible: AppController.outlineDrawerVisible
                width: Math.min(520, Math.max(340, editorArea.width * 0.43))
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: 8
                z: 3
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "本章大纲"
                            color: Appearance.text
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        QButton {
                            text: "×"
                            compact: true
                            onClicked: AppController.outlineDrawerVisible = false
                        }
                    }
                    Text {
                        text: "与大纲模块共享同一章节身份"
                        color: Appearance.dim
                        font.pixelSize: 10
                    }
                    QScrollView {
                        id: drawerScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: availableWidth
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: Appearance.controlSpacing
                            QField {
                                Layout.fillWidth: true
                                label: "章节内容 / 目标"
                                value: root.selectedChapter.summary || ""
                                multiline: true
                                fieldHeight: 75
                                onEdited: AppController.updateChapterField("summary", text)
                            }
                            QField {
                                Layout.fillWidth: true
                                label: "节拍（每行一项）"
                                value: root.selectedChapter.beats || ""
                                multiline: true
                                fieldHeight: 85
                                onEdited: AppController.updateChapterField("beats", text)
                            }
                            Text {
                                text: "登场人物"
                                color: Appearance.muted
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.selectedChapter.cast || "尚未设置登场人物"
                                color: Appearance.accentText
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                            }
                            QButton {
                                objectName: "chapterCastPicker"
                                text: "选择人物 / 临时角色"
                                compact: true
                                enabled: !!root.selectedChapter.id
                                onClicked: AppController.requestCastDialog(root.selectedChapter.id)
                            }
                            QField {
                                Layout.fillWidth: true
                                label: "情绪方向"
                                value: root.selectedChapter.emotion || ""
                                multiline: true
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("emotion", text)
                            }
                            QField {
                                Layout.fillWidth: true
                                label: "主要对话方向"
                                value: root.selectedChapter.dialogue || ""
                                multiline: true
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("dialogue", text)
                            }
                            QField {
                                Layout.fillWidth: true
                                label: "写作重点"
                                value: root.selectedChapter.focus || ""
                                multiline: true
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("focus", text)
                            }
                        }
                    }
                    QButton {
                        text: "在大纲中完整编辑"
                        Layout.fillWidth: true
                        onClicked: {
                            AppController.outlineDrawerVisible = false;
                            AppController.module = "outline";
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: AppController
        function onSelectedChapterChanged(): void {
            root.selectedChapter = AppController.chapterById(AppController.selectedChapterId);
        }
    }
}
