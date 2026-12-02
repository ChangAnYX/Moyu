import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
DK.Popup {
    id: root
    objectName: "castDialog"
    property Item returnFocusItem
    readonly property var dialog: AppController.castDialog

    parent: QQC.Overlay.overlay
    width: Math.min(1000, parent ? parent.width - 32 : 1000)
    height: Math.min(730, parent ? parent.height * 0.9 : 730)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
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
                Text { text: qsTr("本章登场人物"); color: DK.Theme.text; font.pixelSize: 18; font.bold: true }
                Text { width: parent.width; text: root.dialog.chapterLabel || ""; color: DK.Theme.dim; font.pixelSize: 11; elide: Text.ElideRight }
            }
            DK.Button {
                objectName: "castDialogClose"
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                iconName: "cancel"
                compact: true
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 13
            spacing: 12

            Rectangle {
                Layout.preferredWidth: Math.max(260, root.width * 0.45)
                Layout.fillHeight: true
                radius: 10
                color: DK.Theme.sidebar
                border.color: DK.Theme.borderStrong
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
                                delegate: DK.Button {
                                    required property var modelData
                                    text: modelData.label
                                    compact: true
                                    primary: root.dialog.filter === modelData.key
                                    onClicked: AppController.setCastFilter(modelData.key)
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }
                        DK.SearchField {
                            id: castSearch
                            objectName: "castSearch"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            text: root.dialog.search || ""
                            placeholderText: qsTr("搜索姓名、身份、标签或描写")
                            font.pixelSize: 12
                            onTextEdited: AppController.setCastSearch(text)
                        }
                        Text {
                            text: qsTr("%1 项 · 本章已选 %2 人").arg(root.dialog.visibleCount).arg(root.dialog.selectedCount)
                            color: DK.Theme.dim
                            font.pixelSize: 10
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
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
                            color: record.previewing ? AppTheme.selection : "transparent"
                            border.color: record.previewing ? DK.Theme.selectionBorder : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 8
                                DK.CheckBox {
                                    objectName: "castChoice-" + castRow.record.id
                                    checked: castRow.record.selected
                                    onClicked: AppController.toggleCastChoice(castRow.record.id, checked)
                                }
                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: castRow.record.color || AppTheme.violet
                                    Text {
                                        anchors.centerIn: parent
                                        text: castRow.record.title ? castRow.record.title.slice(0, 1) : "?"
                                        color: AppTheme.background
                                        font.bold: true
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.title
                                        color: DK.Theme.text
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.subtitle
                                        color: DK.Theme.dim
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }
                                DK.Button {
                                    text: qsTr("详情")
                                    compact: true
                                    onClicked: AppController.previewCastChoice(castRow.record.id)
                                }
                            }
                        }
                        footer: Text {
                            width: castList.width
                            visible: root.dialog.visibleCount === 0
                            text: qsTr("没有符合条件的人物；可调整筛选，或新建临时角色。")
                            color: DK.Theme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            padding: 12
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                    DK.Button {
                        objectName: "newNpcButton"
                        Layout.margins: 9
                        iconName: "add"
                        text: qsTr("新建临时角色")
                        compact: true
                        onClicked: AppController.beginNewNpc()
                    }
                }
            }

            Rectangle {
                id: castDetailCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: DK.Theme.sidebar
                border.color: DK.Theme.borderStrong
                clip: true
                DK.ScrollView {
                    id: detailScroll
                    scrollBarEdgeItem: castDetailCard
                    anchors.fill: parent
                    anchors.margins: 14
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: Math.max(0, detailScroll.availableWidth - 2)
                        spacing: 10
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new" ? qsTr("新建临时角色")
                                : root.dialog.previewKind === "empty" ? qsTr("人物详情")
                                : (root.dialog.preview ? root.dialog.preview.title : "")
                            color: DK.Theme.text
                            font.pixelSize: 17
                            font.bold: true
                            wrapMode: Text.Wrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new"
                                ? qsTr("可以跨章复用；添加后仍需确认名单才会保存。")
                                : root.dialog.previewKind === "npc"
                                  ? qsTr("临时角色 · 已在 %1 章使用；修改会同步到引用章节。").arg(root.dialog.usage)
                                  : root.dialog.previewKind === "profile" ? qsTr("完整人物卡 · 这里只读预览") : qsTr("点击左侧的详情查看档案，勾选决定是否登场。")
                            color: DK.Theme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                        Text {
                            visible: root.dialog.previewKind === "profile"
                            Layout.fillWidth: true
                            text: root.dialog.profileText || qsTr("暂无详细资料")
                            color: DK.Theme.muted
                            font.pixelSize: 12
                            lineHeight: 1.65
                            wrapMode: Text.Wrap
                        }
                        ColumnLayout {
                            visible: root.dialog.previewKind === "npc" || root.dialog.previewKind === "new"
                            Layout.fillWidth: true
                            spacing: 9
                            QQC.TextField {
                                id: npcName
                                objectName: "npcName"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.title || "" : ""
                                placeholderText: qsTr("姓名（必填）")
                                color: DK.Theme.text
                                placeholderTextColor: DK.Theme.dim
                                onTextEdited: AppController.setCastNpcField("title", text)
                                background: Rectangle { radius: 7; color: DK.Theme.inputBackground; border.color: npcName.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong }
                            }
                            QQC.TextField {
                                id: npcRole
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.role || "" : ""
                                placeholderText: qsTr("身份 / 角色")
                                color: DK.Theme.text
                                placeholderTextColor: DK.Theme.dim
                                onTextEdited: AppController.setCastNpcField("role", text)
                                background: Rectangle { radius: 7; color: DK.Theme.inputBackground; border.color: npcRole.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong }
                            }
                            DK.TextArea {
                                id: npcIntro
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.intro || "" : ""
                                placeholderText: qsTr("简单介绍、动机与故事作用")
                                color: DK.Theme.text
                                placeholderTextColor: DK.Theme.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) AppController.setCastNpcField("intro", text)
                                background: Rectangle { radius: 7; color: DK.Theme.inputBackground; border.color: npcIntro.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong }
                            }
                            DK.TextArea {
                                id: npcAppearance
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.appearance || "" : ""
                                placeholderText: qsTr("外貌与可辨识特征")
                                color: DK.Theme.text
                                placeholderTextColor: DK.Theme.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) AppController.setCastNpcField("appearance", text)
                                background: Rectangle { radius: 7; color: DK.Theme.inputBackground; border.color: npcAppearance.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 7
                                DK.Button {
                                    visible: root.dialog.previewKind === "new"
                                    objectName: "addNpcDraft"
                                    text: qsTr("添加并选入本章")
                                    primary: true
                                    compact: true
                                    onClicked: AppController.addCastNpc()
                                }
                                DK.Button {
                                    visible: root.dialog.previewKind === "npc"
                                    objectName: "promoteNpc"
                                    text: qsTr("升级为人物卡")
                                    compact: true
                                    onClicked: AppController.promoteCastNpc()
                                }
                                DK.Button {
                                    visible: root.dialog.previewKind === "npc"
                                    text: qsTr("移出本章名单")
                                    compact: true
                                    onClicked: AppController.removeCastChoiceFromChapter()
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Text {
                Layout.fillWidth: true
                text: qsTr("人物卡与临时角色均可跨章选用")
                color: DK.Theme.dim
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            DK.Button { text: qsTr("取消"); compact: true; onClicked: root.close() }
            DK.Button {
                objectName: "confirmCast"
                text: qsTr("确认登场名单")
                compact: true
                primary: true
                onClicked: { AppController.confirmCastDialog(); root.close() }
            }
        }
    }
}

