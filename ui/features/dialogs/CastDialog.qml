import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

QPopup {
    id: root
    objectName: "castDialog"
    property Item returnFocusItem
    readonly property var dialog: AppController.castDialog

    parent: T.Overlay.overlay
    width: Math.min(1000, parent ? parent.width - 32 : 1000)
    height: Math.min(730, parent ? parent.height * 0.9 : 730)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    onOpened: castSearch.forceActiveFocus()
    onClosed: {
        AppController.discardCastDialog();
        if (returnFocusItem && returnFocusItem.visible)
            returnFocusItem.forceActiveFocus();
        returnFocusItem = null;
    }

    contentItem: ColumnLayout {
        spacing: 0
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 70
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 100
                spacing: 3
                Text { text: "本章登场人物"; color: Appearance.text; font.pixelSize: 18; font.bold: true }
                Text { width: parent.width; text: root.dialog.chapterLabel || ""; color: Appearance.dim; font.pixelSize: 11; elide: Text.ElideRight }
            }
            QButton {
                objectName: "castDialogClose"
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                compact: true
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 13
            spacing: 12

            Rectangle {
                Layout.preferredWidth: Math.max(260, root.width * 0.45)
                Layout.fillHeight: true
                radius: 10
                color: Appearance.sidebar
                border.color: Appearance.borderStrong
                clip: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 10
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: [
                                    {key: "all", label: "全部"},
                                    {key: "profile", label: "人物卡"},
                                    {key: "npc", label: "临时角色"}
                                ]
                                delegate: QButton {
                                    required property var modelData
                                    text: modelData.label
                                    compact: true
                                    primary: root.dialog.filter === modelData.key
                                    onClicked: AppController.setCastFilter(modelData.key)
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }
                        QTextField {
                            id: castSearch
                            objectName: "castSearch"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            text: root.dialog.search || ""
                            placeholderText: "搜索姓名、身份、标签或描写"
                            color: Appearance.text
                            placeholderTextColor: Appearance.dim
                            font.pixelSize: 12
                            onTextEdited: AppController.setCastSearch(text)
                            background: Rectangle {
                                radius: 7
                                color: Appearance.inputBackground
                                border.color: castSearch.activeFocus ? Appearance.blue : Appearance.borderStrong
                            }
                        }
                        Text {
                            text: root.dialog.visibleCount + " 项 · 本章已选 " + root.dialog.selectedCount + " 人"
                            color: Appearance.dim
                            font.pixelSize: 10
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                    ListView {
                        id: castList
                        objectName: "castList"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: 7
                        clip: true
                        spacing: 3
                        model: AppController.castChoices()
                        delegate: Rectangle {
                            id: castRow
                            required property var record
                            width: castList.width - 14
                            height: 58
                            radius: 7
                            color: record.previewing ? Appearance.selection : "transparent"
                            border.color: record.previewing ? Appearance.selectionBorder : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 8
                                QCheckBox {
                                    objectName: "castChoice-" + castRow.record.id
                                    checked: castRow.record.selected
                                    onClicked: AppController.toggleCastChoice(castRow.record.id, checked)
                                }
                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: castRow.record.color || Appearance.violet
                                    Text {
                                        anchors.centerIn: parent
                                        text: castRow.record.title ? castRow.record.title.slice(0, 1) : "?"
                                        color: Appearance.background
                                        font.bold: true
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.title
                                        color: Appearance.text
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.subtitle
                                        color: Appearance.dim
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }
                                QButton {
                                    text: "详情"
                                    compact: true
                                    onClicked: AppController.previewCastChoice(castRow.record.id)
                                }
                            }
                        }
                        footer: Text {
                            width: castList.width
                            visible: root.dialog.visibleCount === 0
                            text: "没有符合条件的人物；可调整筛选，或新建临时角色。"
                            color: Appearance.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            padding: 12
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                    QButton {
                        objectName: "newNpcButton"
                        Layout.margins: 9
                        text: "＋ 新建临时角色"
                        compact: true
                        onClicked: AppController.beginNewNpc()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: Appearance.sidebar
                border.color: Appearance.borderStrong
                clip: true
                QScrollView {
                    id: detailScroll
                    anchors.fill: parent
                    anchors.margins: 14
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: Math.max(0, detailScroll.availableWidth - 2)
                        spacing: 10
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new" ? "新建临时角色"
                                : root.dialog.previewKind === "empty" ? "人物详情"
                                : (root.dialog.preview ? root.dialog.preview.title : "")
                            color: Appearance.text
                            font.pixelSize: 17
                            font.bold: true
                            wrapMode: Text.Wrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new"
                                ? "可以跨章复用；添加后仍需确认名单才会保存。"
                                : root.dialog.previewKind === "npc"
                                  ? "临时角色 · 已在 " + root.dialog.usage + " 章使用；修改会同步到引用章节。"
                                  : root.dialog.previewKind === "profile" ? "完整人物卡 · 这里只读预览" : "点击左侧的详情查看档案，勾选决定是否登场。"
                            color: Appearance.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                        Text {
                            visible: root.dialog.previewKind === "profile"
                            Layout.fillWidth: true
                            text: root.dialog.profileText || "暂无详细资料"
                            color: Appearance.muted
                            font.pixelSize: 12
                            lineHeight: 1.65
                            wrapMode: Text.Wrap
                        }
                        ColumnLayout {
                            visible: root.dialog.previewKind === "npc" || root.dialog.previewKind === "new"
                            Layout.fillWidth: true
                            spacing: 9
                            QTextField {
                                id: npcName
                                objectName: "npcName"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.title || "" : ""
                                placeholderText: "姓名（必填）"
                                color: Appearance.text
                                placeholderTextColor: Appearance.dim
                                onTextEdited: AppController.setCastNpcField("title", text)
                                background: Rectangle { radius: 7; color: Appearance.inputBackground; border.color: npcName.activeFocus ? Appearance.blue : Appearance.borderStrong }
                            }
                            QTextField {
                                id: npcRole
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.role || "" : ""
                                placeholderText: "身份 / 角色"
                                color: Appearance.text
                                placeholderTextColor: Appearance.dim
                                onTextEdited: AppController.setCastNpcField("role", text)
                                background: Rectangle { radius: 7; color: Appearance.inputBackground; border.color: npcRole.activeFocus ? Appearance.blue : Appearance.borderStrong }
                            }
                            QTextArea {
                                id: npcIntro
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.intro || "" : ""
                                placeholderText: "简单介绍、动机与故事作用"
                                color: Appearance.text
                                placeholderTextColor: Appearance.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) AppController.setCastNpcField("intro", text)
                                background: Rectangle { radius: 7; color: Appearance.inputBackground; border.color: npcIntro.activeFocus ? Appearance.blue : Appearance.borderStrong }
                            }
                            QTextArea {
                                id: npcAppearance
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.appearance || "" : ""
                                placeholderText: "外貌与可辨识特征"
                                color: Appearance.text
                                placeholderTextColor: Appearance.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) AppController.setCastNpcField("appearance", text)
                                background: Rectangle { radius: 7; color: Appearance.inputBackground; border.color: npcAppearance.activeFocus ? Appearance.blue : Appearance.borderStrong }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 7
                                QButton {
                                    visible: root.dialog.previewKind === "new"
                                    objectName: "addNpcDraft"
                                    text: "添加并选入本章"
                                    primary: true
                                    compact: true
                                    onClicked: AppController.addCastNpc()
                                }
                                QButton {
                                    visible: root.dialog.previewKind === "npc"
                                    objectName: "promoteNpc"
                                    text: "升级为人物卡"
                                    compact: true
                                    onClicked: AppController.promoteCastNpc()
                                }
                                QButton {
                                    visible: root.dialog.previewKind === "npc"
                                    text: "移出本章名单"
                                    compact: true
                                    onClicked: AppController.removeCastChoiceFromChapter()
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Text {
                Layout.fillWidth: true
                text: "人物卡与临时角色均可跨章选用"
                color: Appearance.dim
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            QButton { text: "取消"; compact: true; onClicked: root.close() }
            QButton {
                objectName: "confirmCast"
                text: "确认登场名单"
                compact: true
                primary: true
                onClicked: { AppController.confirmCastDialog(); root.close() }
            }
        }
    }
}
