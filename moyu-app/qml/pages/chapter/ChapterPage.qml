import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "chapterPage"
    property var selectedChapter: AppController.chapterById(AppController.selectedChapterId)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: qsTr("WORKFLOW / 04")
                title: qsTr("章节")
                description: qsTr("正文与章节大纲绑定；章节创建与排序在大纲中完成。")
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Button {
                objectName: "outlineDrawerToggle"
                iconName: AppController.outlineDrawerState === AppController.DrawerOpen
                          ? "chevronUp" : "chevronDown"
                iconOnRight: true
                text: AppController.outlineDrawerState === AppController.DrawerOpen
                      ? qsTr("收起大纲") : qsTr("本章大纲")
                onClicked: AppController.outlineDrawerState = AppController.outlineDrawerState === AppController.DrawerOpen
                           ? AppController.DrawerClosed : AppController.DrawerOpen
                Layout.alignment: Qt.AlignBottom
            }
            DK.Button {
                iconName: "readingMode"
                text: qsTr("阅读")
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
                spacing: AppTheme.sectionSpacing
            Panel {
                Layout.preferredWidth: root.width < 1320 ? 155 : 185
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("章节正文")
                            color: DK.Theme.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: AppController.chapterCount
                            color: DK.Theme.dim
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
                            radius: AppTheme.cornerRadius
                            color: itemId === AppController.selectedChapterId ? DK.Theme.blueWash : chapterMouse.containsMouse ? DK.Theme.panelRaised : "transparent"
                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                Text {
                                    text: qsTr("第 ") + number + " 章"
                                    color: DK.Theme.dim
                                    font.pixelSize: 9
                                }
                                Text {
                                    text: title
                                    color: DK.Theme.text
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
                        text: qsTr("新增与排序请前往「大纲 > 章节大纲」")
                        color: DK.Theme.dim
                        font.pixelSize: 9
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }
            }
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 13
                        spacing: 7
                        QQC.TextField {
                            Layout.fillWidth: true
                            text: AppController.chapterTitle
                            onTextEdited: AppController.updateChapterField("title", text)
                            color: DK.Theme.text
                            font.pixelSize: 14
                            font.bold: true
                            background: Rectangle {
                                color: "transparent"
                            }
                        }
                        DK.Button {
                            objectName: "outlineDrawerClose"
                            text: qsTr("B")
                            compact: true
                            onClicked: AppController.notifyUser("段落加粗格式由编辑控件提供")
                        }
                        DK.Button {
                            text: qsTr("I")
                            compact: true
                            onClicked: AppController.notifyUser("斜体格式由编辑控件提供")
                        }
                        DK.Button {
                            text: qsTr("❝")
                            compact: true
                            onClicked: AppController.notifyUser("引用格式由编辑控件提供")
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: DK.Theme.border
                    }
                    DK.TextArea {
                        id: bodyEditor
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 22
                        Layout.rightMargin: 22
                        Layout.topMargin: 16
                        Layout.bottomMargin: 10
                        text: AppController.chapterBody
                        color: DK.Theme.text
                        font.pixelSize: 15
                        font.family: "Microsoft YaHei"
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        persistentSelection: true
                        placeholderText: qsTr("从这里开始写正文…")
                        placeholderTextColor: DK.Theme.dim
                        background: Rectangle {
                            color: "transparent"
                        }
                        onTextChanged: AppController.updateChapterBody(text)
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 43
                        color: DK.Theme.sidebar
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 15
                            anchors.rightMargin: 15
                            Text {
                                text: AppController.currentChapterWords + " 字 · 当前会话暂存"
                                color: DK.Theme.dim
                                font.pixelSize: 10
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            DK.ComboBox {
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
                visible: AppController.outlineDrawerState === AppController.DrawerOpen
                anchors.fill: parent
                color: DK.Theme.scrim
                z: 2
                MouseArea {
                    anchors.fill: parent
                    onClicked: AppController.outlineDrawerState = AppController.DrawerClosed
                }
            }
            Panel {
                id: chapterDrawerCard
                visible: AppController.outlineDrawerState === AppController.DrawerOpen
                width: Math.min(520, Math.max(340, editorArea.width * 0.43))
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: 8
                z: 3
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("本章大纲")
                            color: DK.Theme.text
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        DK.Button {
                            iconName: "cancel"
                            QQC.ToolTip.text: qsTr("关闭大纲")
                            QQC.ToolTip.visible: hovered
                            compact: true
                            onClicked: AppController.outlineDrawerState = AppController.DrawerClosed
                        }
                    }
                    Text {
                        text: qsTr("与大纲模块共享同一章节身份")
                        color: DK.Theme.dim
                        font.pixelSize: 10
                    }
                    DK.ScrollView {
                        id: drawerScroll
                        scrollBarEdgeItem: chapterDrawerCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: availableWidth
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: AppTheme.controlSpacing
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "章节内容 / 目标"
                                value: root.selectedChapter.summary || ""
                                fieldHeight: 75
                                onEdited: AppController.updateChapterField("summary", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "节拍（每行一项）"
                                value: root.selectedChapter.beats || ""
                                fieldHeight: 85
                                onEdited: AppController.updateChapterField("beats", text)
                            }
                            Text {
                                text: qsTr("登场人物")
                                color: DK.Theme.muted
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.selectedChapter.cast || "尚未设置登场人物"
                                color: DK.Theme.blue
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                            }
                            DK.Button {
                                objectName: "chapterCastPicker"
                                text: qsTr("选择人物 / 临时角色")
                                compact: true
                                enabled: !!root.selectedChapter.id
                                onClicked: AppController.requestCastDialog(root.selectedChapter.id)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "情绪方向"
                                value: root.selectedChapter.emotion || ""
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("emotion", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "主要对话方向"
                                value: root.selectedChapter.dialogue || ""
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("dialogue", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "写作重点"
                                value: root.selectedChapter.focus || ""
                                fieldHeight: 60
                                onEdited: AppController.updateChapterField("focus", text)
                            }
                        }
                    }
                    DK.Button {
                        text: qsTr("在大纲中完整编辑")
                        Layout.fillWidth: true
                        onClicked: {
                            AppController.outlineDrawerState = AppController.DrawerClosed;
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

