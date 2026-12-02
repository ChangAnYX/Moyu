import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

DK.Popup {
    id: root
    objectName: "referenceDialog"
    property Item returnFocusItem
    readonly property var dialog: AppController.referenceDialog

    parent: QQC.Overlay.overlay
    width: Math.min(1100, parent ? parent.width - 32 : 1100)
    height: Math.min(750, parent ? parent.height * 0.9 : 750)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
    onOpened: referenceSearch.forceActiveFocus()
    onClosed: {
        AppController.discardReferenceDialog();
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
                Text { text: qsTr("选择参考资料"); color: DK.Theme.text; font.pixelSize: 18; font.bold: true }
                Text { width: parent.width; text: root.dialog.objectLabel || ""; color: DK.Theme.dim; font.pixelSize: 11; elide: Text.ElideRight }
            }
            DK.Button {
                objectName: "referenceDialogClose"
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                iconName: "cancel"
                compact: true
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 13
            spacing: 9

            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                DK.SearchField {
                    id: referenceSearch
                    objectName: "referenceSearch"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    text: root.dialog.search || ""
                    placeholderText: qsTr("搜索标题或全文：人物、设定、大纲、正文…")
                    font.pixelSize: 11
                    onTextEdited: AppController.setReferenceSearch(text)
                }
                DK.ComboBox {
                    id: scopePicker
                    objectName: "referenceScope"
                    Layout.preferredWidth: 165
                    Layout.preferredHeight: 36
                    model: root.dialog.scopes || []
                    textRole: "label"
                    currentIndex: root.dialog.scopeIndex || 0
                    onActivated: AppController.setReferenceScope(root.dialog.scopes[index].id)
                }
                DK.Button {
                    objectName: "selectAllReferences"
                    text: qsTr("全选筛选结果")
                    compact: true
                    enabled: root.dialog.visibleCount > 0
                    onClicked: AppController.selectAllVisibleReferences()
                }
                DK.Button {
                    objectName: "clearReferences"
                    text: qsTr("清空已选")
                    compact: true
                    onClicked: AppController.clearReferenceChoices()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 8
                color: AppTheme.selection
                border.color: DK.Theme.borderStrong
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Text { text: qsTr("固定上下文"); color: AppTheme.violet; font.pixelSize: 10 }
                    DK.Button {
                        text: qsTr("当前对象 · 预览")
                        compact: true
                        onClicked: AppController.previewReferenceChoice("fixed:object")
                    }
                    DK.Button {
                        text: qsTr("项目创作规则 · 预览")
                        compact: true
                        onClicked: AppController.previewReferenceChoice("fixed:rules")
                    }
                    Item { Layout.fillWidth: true }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: root.dialog.filters || []
                    delegate: DK.Button {
                        required property var modelData
                        text: modelData.label + "  " + modelData.count
                        compact: true
                        primary: modelData.id === "selected" ? root.dialog.selectedOnly
                            : modelData.id === "all" ? root.dialog.filter === "all" && !root.dialog.selectedOnly
                            : root.dialog.filter === modelData.id
                        onClicked: AppController.setReferenceFilter(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: Math.max(300, root.width * 0.47)
                    Layout.fillHeight: true
                    radius: 10
                    color: DK.Theme.inputBackground
                    border.color: DK.Theme.borderStrong
                    clip: true
                    ListView {
                        id: referenceList
                        objectName: "referenceList"
                        anchors.fill: parent
                        anchors.margins: 7
                        clip: true
                        spacing: 6
                        model: AppController.referenceChoices()
                        delegate: Rectangle {
                            id: referenceRow
                            required property var record
                            width: referenceList.width - 14
                            height: 69
                            radius: 7
                            color: record.selected ? AppTheme.selection : DK.Theme.panelRaised
                            border.color: record.previewing ? DK.Theme.blue : record.selected ? DK.Theme.selectionBorder : DK.Theme.borderStrong
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 7
                                DK.CheckBox {
                                    objectName: "referenceChoice-" + referenceRow.record.id
                                    checked: referenceRow.record.selected
                                    onClicked: AppController.toggleReferenceChoice(referenceRow.record.id, checked)
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        Layout.fillWidth: true
                                        text: referenceRow.record.title
                                        color: DK.Theme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: referenceRow.record.preview
                                        color: DK.Theme.dim
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }
                                DK.Button {
                                    text: qsTr("预览")
                                    compact: true
                                    onClicked: AppController.previewReferenceChoice(referenceRow.record.id)
                                }
                            }
                        }
                        footer: Text {
                            width: referenceList.width
                            visible: root.dialog.visibleCount === 0
                            text: qsTr("没有符合条件的资料；可更换分类、范围或搜索词。")
                            color: DK.Theme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            padding: 12
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: DK.Theme.panelRaised
                    border.color: DK.Theme.borderStrong
                    clip: true
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 47
                            Layout.leftMargin: 12
                            Layout.rightMargin: 9
                            Text {
                                Layout.fillWidth: true
                                text: root.dialog.previewTitle || "资料预览"
                                color: DK.Theme.text
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            DK.ComboBox {
                                id: bodyModePicker
                                objectName: "referenceBodyMode"
                                visible: root.dialog.previewIsBody || false
                                Layout.preferredWidth: visible ? 128 : 0
                                Layout.preferredHeight: 30
                                model: ["引用全文", "仅末尾三段"]
                                currentIndex: root.dialog.bodyMode === "tail" ? 1 : 0
                                onActivated: AppController.setReferenceBodyMode(index === 1 ? "tail" : "full")
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                        DK.ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            DK.TextArea {
                                text: root.dialog.previewText || ""
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.Wrap
                                color: DK.Theme.muted
                                font.pixelSize: 12
                                leftPadding: 12
                                rightPadding: 12
                                topPadding: 11
                                bottomPadding: 11
                                background: null
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 12
                            Layout.rightMargin: 12
                            Layout.preferredHeight: 30
                            text: root.dialog.previewWordCount + " 字 · "
                                + (root.dialog.previewIsBody
                                    ? (root.dialog.bodyMode === "tail" ? "引用末尾三段" : "引用正文全文")
                                    : "完整资料") + "；预览不会自动勾选。"
                            color: DK.Theme.dim
                            font.pixelSize: 10
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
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
                text: qsTr("已选 ") + root.dialog.selectedCount + " 项 · 约 " + root.dialog.wordCount
                    + " 字（含固定上下文）· 列表 " + root.dialog.visibleCount + " 项"
                color: DK.Theme.dim
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            DK.Button { text: qsTr("取消"); compact: true; onClicked: root.close() }
            DK.Button {
                objectName: "confirmReferences"
                text: qsTr("确认资料")
                compact: true
                primary: true
                onClicked: { AppController.confirmReferenceDialog(); root.close() }
            }
        }
    }
}

