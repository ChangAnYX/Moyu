pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "ideasPage"
    property string query: ""
    property string typeFilter: "全部类型"
    property string editingId: ""
    property string deletingId: ""
    readonly property var types: ["情节", "人物", "世界设定", "场景", "对白", "主题", "资料", "其他"]
    readonly property var statuses: ["待整理", "已采用", "暂存"]
    readonly property var filteredIdeas: {
        const entries = AppController.ideaCount >= 0 ? AppController.ideas() : []
        const needle = query.trim().toLocaleLowerCase()
        const result = []
        for (const idea of entries) {
            let haystack = (idea.title || "") + " " + (idea.content || "")
            for (const tag of idea.tags || []) haystack += " " + tag
            if ((typeFilter === "全部类型" || idea.type === typeFilter)
                    && haystack.toLocaleLowerCase().indexOf(needle) >= 0) result.push(idea)
        }
        return result
    }

    function resetCapture() {
        editingId = ""
        ideaTitle.clear()
        ideaContent.clear()
        ideaTags.clear()
        captureType.currentIndex = 0
        captureStatus.currentIndex = 0
    }
    function capture() {
        const id = AppController.saveIdea({ id: editingId, title: ideaTitle.text,
            content: ideaContent.text, type: captureType.currentText,
            tags: ideaTags.text, status: captureStatus.currentText })
        if (id) {
            resetCapture()
            ideaContent.forceActiveFocus()
        }
    }
    function editIdea(idea) {
        editingId = idea.id
        ideaTitle.text = idea.title || ""
        ideaContent.text = idea.content || ""
        const tags = []
        for (const tag of idea.tags || []) tags.push(tag)
        ideaTags.text = tags.join(", ")
        captureType.currentIndex = Math.max(0, types.indexOf(idea.type))
        captureStatus.currentIndex = Math.max(0, statuses.indexOf(idea.status))
        ideaTitle.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: DK.Theme.pageMargin
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: DK.Theme.pageHeaderHeight
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text { text: "WORKSPACE / INBOX"; color: DK.Theme.blue; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.5 }
                Text { text: "灵感收件箱"; color: DK.Theme.text; font.pixelSize: 25; font.bold: true }
                Text {
                    Layout.fillWidth: true
                    text: "所有灵感统一保存在这里，与当前项目无关。先记下想法，之后再整理。"
                    color: DK.Theme.muted; font.pixelSize: 12; wrapMode: Text.Wrap
                }
            }
            Rectangle {
                Layout.preferredWidth: ideaCountLabel.implicitWidth + 18
                Layout.preferredHeight: 25
                radius: DK.Theme.badgeRadius
                color: DK.Theme.panelRaised
                border.color: DK.Theme.borderStrong
                Text { id: ideaCountLabel; anchors.centerIn: parent; text: AppController.ideaCount + " 条灵感"; color: DK.Theme.muted; font.pixelSize: 10 }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16
            DK.Panel {
                Layout.preferredWidth: Math.max(270, Math.min(385, root.width * 0.36))
                Layout.preferredHeight: captureContent.implicitHeight + 34
                Layout.alignment: Qt.AlignTop
                ColumnLayout {
                    id: captureContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 17
                    spacing: 12
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text { text: root.editingId ? "编辑灵感" : "快速记录"; color: DK.Theme.text; font.pixelSize: 14; font.bold: true }
                        Text { text: "突发想法不必先归类完整；Ctrl + Enter 可保存"; color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap }
                    }
                    Text { text: "一句话标题"; color: DK.Theme.muted; font.pixelSize: 11 }
                    DK.TextField {
                        id: ideaTitle
                        objectName: "ideaTitle"
                        Layout.fillWidth: true
                        placeholderText: "例如：反派其实在保护主角"
                        font.pixelSize: 12
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                                root.capture(); event.accepted = true
                            }
                        }
                    }
                    Text { text: "灵感内容"; color: DK.Theme.muted; font.pixelSize: 11 }
                    DK.TextArea {
                        id: ideaContent
                        objectName: "ideaContent"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        placeholderText: "记下画面、对白、冲突、设定或一个尚未成形的问题……"
                        font.pixelSize: 12
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                                root.capture(); event.accepted = true
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Text { text: "类型"; color: DK.Theme.muted; font.pixelSize: 11 }
                            DK.ComboBox { id: captureType; Layout.fillWidth: true; model: root.types; font.pixelSize: 11 }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Text { text: "标签"; color: DK.Theme.muted; font.pixelSize: 11 }
                            DK.TextField { id: ideaTags; Layout.fillWidth: true; placeholderText: "伏笔, 转折"; font.pixelSize: 11 }
                        }
                    }
                    ColumnLayout {
                        visible: root.editingId !== ""
                        Layout.fillWidth: true
                        spacing: 5
                        Text { text: "整理状态"; color: DK.Theme.muted; font.pixelSize: 11 }
                        DK.ComboBox { id: captureStatus; Layout.fillWidth: true; model: root.statuses; font.pixelSize: 11 }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        DK.Button {
                            objectName: "ideaSave"
                            text: root.editingId ? "保存修改" : "＋ 保存灵感"
                            primary: true
                            onClicked: root.capture()
                        }
                        DK.Button {
                            visible: root.editingId !== ""
                            text: "取消编辑"
                            onClicked: root.resetCapture()
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "全部记录"; color: DK.Theme.text; font.pixelSize: 13; font.bold: true }
                        Text { text: "显示 " + root.filteredIdeas.length + " / " + AppController.ideaCount + " 条"; color: DK.Theme.dim; font.pixelSize: 11 }
                    }
                    DK.TextField {
                        objectName: "ideaSearch"
                        Layout.preferredWidth: 190
                        placeholderText: "搜索标题、内容或标签"
                        font.pixelSize: 11
                        onTextChanged: root.query = text
                    }
                    DK.ComboBox {
                        Layout.preferredWidth: 125
                        model: ["全部类型"].concat(root.types)
                        font.pixelSize: 11
                        onActivated: root.typeFilter = currentText
                    }
                }
                DK.ScrollView {
                    id: libraryScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: availableWidth
                    Flow {
                        width: libraryScroll.availableWidth
                        spacing: 10
                        Repeater {
                            model: root.filteredIdeas
                            delegate: DK.Panel {
                                id: ideaCard
                                required property var modelData
                                readonly property var idea: modelData
                                width: Math.max(240, Math.floor((libraryScroll.availableWidth - 10) / Math.max(1, Math.floor((libraryScroll.availableWidth + 10) / 250))))
                                height: Math.max(190, cardContents.implicitHeight + 28)
                                ColumnLayout {
                                    id: cardContents
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 14
                                    spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Rectangle {
                                            Layout.preferredWidth: typeText.implicitWidth + 12
                                            Layout.preferredHeight: 21
                                            radius: DK.Theme.badgeRadius
                                            color: DK.Theme.blueWash
                                            border.color: DK.Theme.selectionBorder
                                            Text { id: typeText; anchors.centerIn: parent; text: ideaCard.idea.type || "其他"; color: DK.Theme.accentText; font.pixelSize: 10 }
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ideaCard.idea.createdAt ? Qt.formatDateTime(new Date(Number(ideaCard.idea.createdAt)), "yyyy/M/d HH:mm") : "旧记录"
                                            color: DK.Theme.dim; font.pixelSize: 10
                                        }
                                    }
                                    Text { Layout.fillWidth: true; text: ideaCard.idea.title || "未命名灵感"; color: DK.Theme.text; font.pixelSize: 14; font.bold: true; wrapMode: Text.Wrap }
                                    Text {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.min(110, Math.max(36, implicitHeight))
                                        text: ideaCard.idea.content || ""
                                        color: DK.Theme.muted; font.pixelSize: 12; lineHeight: 1.5
                                        wrapMode: Text.Wrap; elide: Text.ElideRight
                                    }
                                    Flow {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: childrenRect.height
                                        spacing: 5
                                        Repeater {
                                            model: ideaCard.idea.tags || []
                                            delegate: DK.Chip {
                                                required property string modelData
                                                text: "#" + modelData
                                                height: 20
                                                outlineColor: DK.Theme.borderStrong
                                            }
                                        }
                                    }
                                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            Layout.fillWidth: true
                                            text: ideaCard.idea.status || "待整理"
                                            color: ideaCard.idea.status === "已采用" ? DK.Theme.mint : DK.Theme.amber
                                            font.pixelSize: 10
                                        }
                                        DK.Button { text: "编辑"; compact: true; onClicked: root.editIdea(ideaCard.idea) }
                                        DK.Button {
                                            text: "删除"; compact: true
                                            onClicked: { root.deletingId = ideaCard.idea.id; deletePopup.open() }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Text {
                    visible: root.filteredIdeas.length === 0
                    Layout.fillWidth: true
                    text: "没有符合条件的灵感。换个筛选条件，或先记下一条。"
                    color: DK.Theme.muted; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    QQC.Popup {
        id: deletePopup
        anchors.centerIn: parent
        width: 400
        height: 170
        modal: true
        focus: true
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
        background: Rectangle { color: DK.Theme.panel; border.color: DK.Theme.borderStrong; radius: DK.Theme.popupRadius }
        contentItem: ColumnLayout {
            anchors.margins: 16
            spacing: 12
            Text { text: "删除灵感"; color: DK.Theme.text; font.pixelSize: 16; font.bold: true }
            Text { Layout.fillWidth: true; text: "确定删除这条灵感？此操作不可恢复。"; color: DK.Theme.muted; font.pixelSize: 12; wrapMode: Text.Wrap }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                DK.Button { text: "取消"; onClicked: deletePopup.close() }
                DK.Button {
                    text: "删除"; primary: true
                    onClicked: {
                        AppController.removeIdea(root.deletingId)
                        if (root.editingId === root.deletingId) root.resetCapture()
                        deletePopup.close()
                    }
                }
            }
        }
    }
}
