pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "ideasPage"
    property bool embedded: false
    property string query: ""
    property string typeFilter: "全部类型"
    property string editingId: ""
    property string deletingId: ""
    property string errorMessage: ""
    property var ideaRows: []
    readonly property var types: ["情节", "人物", "世界设定", "场景", "对白", "主题", "资料", "其他"]
    readonly property var statuses: ["待整理", "已采用", "暂存"]
    readonly property var filteredIdeas: {
        const entries = ideaRows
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

    Component.onCompleted: reloadIdeas()
    Connections {
        target: IdeaController
        function onChanged() { root.reloadIdeas() }
    }

    function reloadIdeas() {
        const response = IdeaController.ideas("", false)
        if (response.code !== 200) {
            errorMessage = response.message || qsTr("加载灵感失败")
            return
        }
        const result = []
        for (const row of response.data || []) {
            const tagResponse = IdeaController.tags(row.id, false)
            if (tagResponse.code !== 200) {
                errorMessage = tagResponse.message || qsTr("加载标签失败")
                return
            }
            const tags = []
            for (const tag of tagResponse.data || []) tags.push(tag.tag)
            result.push(Object.assign({}, row, {
                type: row.type_code, status: row.status_code,
                createdAt: row.created_at_ms, tags: tags
            }))
        }
        ideaRows = result
        errorMessage = ""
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
        const content = ideaContent.text.trim()
        let title = ideaTitle.text.trim()
        if (!title && !content) {
            errorMessage = qsTr("先写下灵感内容或标题")
            return
        }
        if (!title) title = content.slice(0, 32)
        const tags = []
        for (const entry of ideaTags.text.split(/[,，、]/)) {
            const tag = entry.trim()
            if (tag && tags.indexOf(tag) < 0) tags.push(tag)
        }
        const fields = {
            title: title, content: content,
            type_code: captureType.currentText,
            status_code: captureStatus.currentText
        }
        let response
        if (editingId) {
            const current = IdeaController.idea(editingId)
            if (current.code !== 200) response = current
            else {
                const record = Object.assign({}, current.data, fields)
                response = IdeaController.updateIdeaWithTags(record, tags)
            }
        } else {
            response = IdeaController.createIdeaWithTags(fields, tags)
        }
        if (response.code !== 200) {
            errorMessage = response.message || qsTr("保存灵感失败")
            return
        }
        resetCapture()
        reloadIdeas()
        ideaContent.forceActiveFocus()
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
        anchors.margins: root.embedded ? 0 : AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            visible: !root.embedded
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillWidth: true
                eyebrow: qsTr("WORKSPACE / INBOX")
                title: qsTr("灵感收件箱")
                description: qsTr("所有灵感统一保存在这里，与当前项目无关。先记下想法，之后再整理。")
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.preferredWidth: ideaCountLabel.implicitWidth + 18
                Layout.preferredHeight: 25
                Layout.alignment: Qt.AlignBottom
                radius: Math.min(AppTheme.controlRadius, height / 2)
                color: AppTheme.panelRaised
                border.color: AppTheme.borderStrong
                Text { id: ideaCountLabel; anchors.centerIn: parent; text: root.ideaRows.length + " 条灵感"; color: AppTheme.muted; font.pixelSize: 10 }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16
            Panel {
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
                        Text { text: root.editingId ? "编辑灵感" : "快速记录"; color: AppTheme.text; font.pixelSize: 14; font.bold: true }
                        Text { text: qsTr("突发想法不必先归类完整；Ctrl + Enter 可保存"); color: AppTheme.dim; font.pixelSize: 10; wrapMode: Text.Wrap }
                    }
                    Text { text: qsTr("一句话标题"); color: AppTheme.muted; font.pixelSize: 11 }
                    QQC.TextField {
                        id: ideaTitle
                        objectName: "ideaTitle"
                        Layout.fillWidth: true
                        placeholderText: qsTr("灵感标题")
                        color: AppTheme.text
                        placeholderTextColor: AppTheme.dim
                        font.pixelSize: 12
                        background: Rectangle {
                            color: AppTheme.inputBackground
                            border.color: ideaTitle.activeFocus ? AppTheme.blue : AppTheme.borderStrong
                            radius: AppTheme.panelRadius
                        }
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                                root.capture(); event.accepted = true
                            }
                        }
                    }
                    Text { text: qsTr("灵感内容"); color: AppTheme.muted; font.pixelSize: 11 }
                    DK.TextArea {
                        id: ideaContent
                        objectName: "ideaContent"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        placeholderText: qsTr("记下画面、对白、冲突、设定或一个尚未成形的问题……")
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
                            Text { text: qsTr("类型"); color: AppTheme.muted; font.pixelSize: 11 }
                            DK.ComboBox { id: captureType; Layout.fillWidth: true; model: root.types; font.pixelSize: 11 }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Text { text: qsTr("标签"); color: AppTheme.muted; font.pixelSize: 11 }
                            QQC.TextField {
                                id: ideaTags
                                Layout.fillWidth: true
                                placeholderText: qsTr("伏笔, 转折")
                                color: AppTheme.text
                                placeholderTextColor: AppTheme.dim
                                font.pixelSize: 11
                                background: Rectangle {
                                    color: AppTheme.inputBackground
                                    border.color: ideaTags.activeFocus ? AppTheme.blue : AppTheme.borderStrong
                                    radius: AppTheme.panelRadius
                                }
                            }
                        }
                    }
                    ColumnLayout {
                        visible: root.editingId !== ""
                        Layout.fillWidth: true
                        spacing: 5
                        Text { text: qsTr("整理状态"); color: AppTheme.muted; font.pixelSize: 11 }
                        DK.ComboBox { id: captureStatus; Layout.fillWidth: true; model: root.statuses; font.pixelSize: 11 }
                    }
                    Text {
                        visible: root.errorMessage !== ""
                        Layout.fillWidth: true
                        text: root.errorMessage
                        color: AppTheme.dangerText
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        DK.Button {
                            objectName: "ideaSave"
                            iconName: root.editingId ? "save" : "add"
                            text: root.editingId ? qsTr("保存修改") : qsTr("保存灵感")
                            primary: true
                            onClicked: root.capture()
                        }
                        DK.Button {
                            visible: root.editingId !== ""
                            text: qsTr("取消编辑")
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
                        Text { text: qsTr("全部记录"); color: AppTheme.text; font.pixelSize: 13; font.bold: true }
                        Text { text: qsTr("显示 ") + root.filteredIdeas.length + " / " + root.ideaRows.length + " 条"; color: AppTheme.dim; font.pixelSize: 11 }
                    }
                    QQC.TextField {
                        objectName: "ideaSearch"
                        Layout.preferredWidth: 190
                        placeholderText: qsTr("搜索标题、内容或标签")
                        color: AppTheme.text
                        placeholderTextColor: AppTheme.dim
                        font.pixelSize: 11
                        background: Rectangle {
                            color: AppTheme.inputBackground
                            border.color: AppTheme.borderStrong
                            radius: AppTheme.panelRadius
                        }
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
                    contentWidth: width
                    Flow {
                        width: libraryScroll.width - 12
                        spacing: 10
                        Repeater {
                            model: root.filteredIdeas.length
                            delegate: Panel {
                                id: ideaCard
                                required property int index
                                readonly property var idea: root.filteredIdeas[index] || ({})
                                width: {
                                    const columns = Math.max(1, Math.floor((parent.width + 10) / 250));
                                    return Math.floor((parent.width - (columns - 1) * 10) / columns);
                                }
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
                                            radius: Math.min(AppTheme.controlRadius, height / 2)
                                            color: AppTheme.blueWash
                                            border.color: AppTheme.selectionBorder
                                            Text { id: typeText; anchors.centerIn: parent; text: ideaCard.idea.type || "其他"; color: AppTheme.blue; font.pixelSize: 10 }
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ideaCard.idea.createdAt ? Qt.formatDateTime(new Date(Number(ideaCard.idea.createdAt)), "yyyy/M/d HH:mm") : "旧记录"
                                            color: AppTheme.dim; font.pixelSize: 10
                                        }
                                    }
                                    Text { Layout.fillWidth: true; text: ideaCard.idea.title || "未命名灵感"; color: AppTheme.text; font.pixelSize: 14; font.bold: true; wrapMode: Text.Wrap }
                                    Text {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.min(110, Math.max(36, implicitHeight))
                                        text: ideaCard.idea.content || ""
                                        color: AppTheme.muted; font.pixelSize: 12; lineHeight: 1.5
                                        wrapMode: Text.Wrap; elide: Text.ElideRight
                                    }
                                    Flow {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: childrenRect.height
                                        spacing: 5
                                        Repeater {
                                            model: (ideaCard.idea.tags || []).length
                                            delegate: DK.Chip {
                                                required property int index
                                                text: qsTr("#") + ideaCard.idea.tags[index]
                                                height: 20
                                                outlineColor: AppTheme.borderStrong
                                            }
                                        }
                                    }
                                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            Layout.fillWidth: true
                                            text: ideaCard.idea.status || "待整理"
                                            color: ideaCard.idea.status === "已采用" ? AppTheme.mint : AppTheme.amber
                                            font.pixelSize: 10
                                        }
                                        CompactButton { text: qsTr("编辑"); onClicked: root.editIdea(ideaCard.idea) }
                                        CompactButton {
                                            text: qsTr("删除");
                                            onClicked: {
                                                root.errorMessage = ""
                                                root.deletingId = ideaCard.idea.id
                                                deletePopup.open()
                                            }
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
                    text: qsTr("没有符合条件的灵感。换个筛选条件，或先记下一条。")
                    color: AppTheme.muted; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter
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
        background: Rectangle { color: AppTheme.panel; border.color: AppTheme.borderStrong; radius: AppTheme.panelRadius }
        contentItem: ColumnLayout {
            anchors.margins: 16
            spacing: 12
            Text { text: qsTr("删除灵感"); color: AppTheme.text; font.pixelSize: 16; font.bold: true }
            Text { Layout.fillWidth: true; text: qsTr("确定删除这条灵感？此操作不可恢复。"); color: AppTheme.muted; font.pixelSize: 12; wrapMode: Text.Wrap }
            Text {
                visible: root.errorMessage !== ""
                Layout.fillWidth: true
                text: root.errorMessage
                color: AppTheme.dangerText
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                DK.Button { text: qsTr("取消"); onClicked: deletePopup.close() }
                DK.Button {
                    text: qsTr("删除"); primary: true
                    onClicked: {
                        const response = IdeaController.deleteIdea(root.deletingId)
                        if (response.code === 200) {
                            if (root.editingId === root.deletingId) root.resetCapture()
                            deletePopup.close()
                            root.reloadIdeas()
                        } else {
                            root.errorMessage = response.message || qsTr("删除灵感失败")
                        }
                    }
                }
            }
        }
    }
}
