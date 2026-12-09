pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils

Item {
    id: root
    objectName: "ideasPage"
    readonly property string entityKey: "ideas"
    property bool embedded: false
    property string query: ""
    property string typeFilter: "全部类型"
    property string editingId: ""
    property string deletingId: ""
    property string loadError: ""
    property string saveError: ""
    property string deleteError: ""
    property var ideaRows: []
    readonly property var types: ["情节", "人物", "世界设定", "场景", "对白", "主题", "资料", "其他"]
    readonly property var statuses: ["待整理", "已采用", "暂存"]
    readonly property var filteredIdeas: {
        const entries = ideaRows
        const needle = query.trim().toLocaleLowerCase()
        const result = []
        for (const idea of entries) {
            let haystack = (idea.title || "") + " " + (idea.content || "")
            haystack += " " + (idea.category || "")
            if ((typeFilter === "全部类型" || idea.type === typeFilter)
                    && haystack.toLocaleLowerCase().indexOf(needle) >= 0) result.push(idea)
        }
        return result
    }

    Component.onCompleted: reloadIdeas()
    function reloadIdeas() {
        try {
            const page = EntityAPI.listAll(root.entityKey, {
                filters: [{ field: "is_archive", op: "eq", value: false }],
                sort: [{ field: "created_at_ms", order: "desc" }]
            })
            const result = []
            for (const row of page.rows) {
                result.push(Object.assign({}, row, {
                    type: row.type_code, status: row.status_code,
                    createdAt: row.created_at_ms
                }))
            }
            ideaRows = result
            loadError = ""
            return true
        } catch (error) {
            console.warn("Idea list failed:", error.code, error.message)
            loadError = ApiUtils.userMessage(error, qsTr("加载灵感失败"), {
                400: qsTr("灵感查询参数无效"),
                500: qsTr("无法读取灵感，请稍后重试")
            })
            return false
        }
    }

    function resetCapture() {
        editingId = ""
        saveError = ""
        ideaTitle.clear()
        ideaContent.clear()
        ideaCategory.clear()
        captureType.currentIndex = 0
        captureStatus.currentIndex = 0
    }
    function capture() {
        const content = ideaContent.text.trim()
        let title = ideaTitle.text.trim()
        if (!title && !content) {
            saveError = qsTr("先写下灵感内容或标题")
            return
        }
        if (!title) title = content.slice(0, 32)
        const fields = {
            title: title, content: content,
            category: ideaCategory.text.trim(),
            type_code: captureType.currentText,
            status_code: captureStatus.currentText
        }
        try {
            if (editingId)
                EntityAPI.update(root.entityKey, editingId, fields)
            else
                EntityAPI.create(root.entityKey, fields)
        } catch (error) {
            console.warn("Idea save failed:", error.code, error.message)
            saveError = ApiUtils.userMessage(error, qsTr("保存灵感失败"), {
                400: qsTr("灵感内容无效，请检查后重试"),
                404: qsTr("灵感已不存在，请刷新列表"),
                500: qsTr("无法保存灵感，请稍后重试")
            })
            return
        }
        resetCapture()
        if (reloadIdeas()) ideaContent.forceActiveFocus()
        else loadError = qsTr("已保存灵感，但刷新列表失败")
    }
    function editIdea(idea) {
        editingId = idea.id
        saveError = ""
        ideaTitle.text = idea.title || ""
        ideaContent.text = idea.content || ""
        ideaCategory.text = idea.category || ""
        captureType.currentIndex = Math.max(0, types.indexOf(idea.type))
        captureStatus.currentIndex = Math.max(0, statuses.indexOf(idea.status))
        ideaTitle.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.embedded ? 0 : AppTheme.spacingLg
        spacing: AppTheme.spacingLg

        PageHeader {
            Layout.fillWidth: true
            eyebrow: qsTr("WORKSPACE / INBOX")
            title: qsTr("灵感收件箱")
            description: qsTr("所有灵感统一保存在这里，与当前项目无关。先记下想法，之后再整理。")

            Rectangle {
                Layout.preferredWidth: ideaCountLabel.implicitWidth + 18
                Layout.preferredHeight: 25
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                radius: Math.min(AppTheme.controlRadius, height / 2)
                color: AppTheme.surfaceContainerHigh
                border.color: AppTheme.outline
                Text { id: ideaCountLabel; anchors.centerIn: parent; text: root.ideaRows.length + " 条灵感"; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.spacingLg
            Panel {
                Layout.preferredWidth: Math.max(270, Math.min(385, root.width * 0.36))
                Layout.preferredHeight: captureContent.implicitHeight + 34
                Layout.alignment: Qt.AlignTop
                ColumnLayout {
                    id: captureContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: AppTheme.spacingLg
                    spacing: AppTheme.spacingMd
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: AppTheme.spacingXs
                        Text { text: root.editingId ? "编辑灵感" : "快速记录"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true }
                        Text { text: qsTr("突发想法不必先归类完整；Ctrl + Enter 可保存"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                    }
                    Text { text: qsTr("一句话标题"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                    QQC.TextField {
                        id: ideaTitle
                        objectName: "ideaTitle"
                        Layout.fillWidth: true
                        placeholderText: qsTr("灵感标题")
                        color: AppTheme.textPrimary
                        placeholderTextColor: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeBody
                        background: Rectangle {
                            color: AppTheme.surfaceContainer
                            border.color: ideaTitle.activeFocus ? AppTheme.accent : AppTheme.outline
                            radius: AppTheme.panelRadius
                        }
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                                root.capture(); event.accepted = true
                            }
                        }
                    }
                    Text { text: qsTr("灵感内容"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                    DK.TextArea {
                        id: ideaContent
                        objectName: "ideaContent"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        placeholderText: qsTr("记下画面、对白、冲突、设定或一个尚未成形的问题……")
                        font.pixelSize: AppTheme.fontSizeBody
                        Keys.onPressed: event => {
                            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                                root.capture(); event.accepted = true
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: AppTheme.spacingSm
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: AppTheme.spacingSm
                            Text { text: qsTr("类型"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                            DK.ComboBox { id: captureType; Layout.fillWidth: true; model: root.types; font.pixelSize: AppTheme.fontSizeBodySmall }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: AppTheme.spacingSm
                            Text { text: qsTr("分类"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                            QQC.TextField {
                                id: ideaCategory
                                Layout.fillWidth: true
                                placeholderText: qsTr("例如：伏笔")
                                color: AppTheme.textPrimary
                                placeholderTextColor: AppTheme.textTertiary
                                font.pixelSize: AppTheme.fontSizeBodySmall
                                background: Rectangle {
                                    color: AppTheme.surfaceContainer
                                    border.color: ideaCategory.activeFocus ? AppTheme.accent : AppTheme.outline
                                    radius: AppTheme.panelRadius
                                }
                            }
                        }
                    }
                    ColumnLayout {
                        visible: root.editingId !== ""
                        Layout.fillWidth: true
                        spacing: AppTheme.spacingSm
                        Text { text: qsTr("整理状态"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall }
                        DK.ComboBox { id: captureStatus; Layout.fillWidth: true; model: root.statuses; font.pixelSize: AppTheme.fontSizeBodySmall }
                    }
                    Text {
                        visible: root.saveError !== ""
                        Layout.fillWidth: true
                        text: root.saveError
                        color: AppTheme.errorColor
                        font.pixelSize: AppTheme.fontSizeBodySmall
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
                spacing: AppTheme.spacingMd
                RowLayout {
                    Layout.fillWidth: true
                    spacing: AppTheme.spacingSm
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: AppTheme.spacingXs
                        Text { text: qsTr("全部记录"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }
                        Text { text: qsTr("显示 ") + root.filteredIdeas.length + " / " + root.ideaRows.length + " 条"; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeBodySmall }
                    }
                    QQC.TextField {
                        objectName: "ideaSearch"
                        Layout.preferredWidth: 190
                        placeholderText: qsTr("搜索标题、内容或分类")
                        color: AppTheme.textPrimary
                        placeholderTextColor: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeBodySmall
                        background: Rectangle {
                            color: AppTheme.surfaceContainer
                            border.color: AppTheme.outline
                            radius: AppTheme.panelRadius
                        }
                        onTextChanged: root.query = text
                    }
                    DK.ComboBox {
                        Layout.preferredWidth: 125
                        model: ["全部类型"].concat(root.types)
                        font.pixelSize: AppTheme.fontSizeBodySmall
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
                        spacing: AppTheme.spacingSm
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
                                    anchors.margins: AppTheme.spacingMd
                                    spacing: AppTheme.spacingSm
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Rectangle {
                                            Layout.preferredWidth: typeText.implicitWidth + 12
                                            Layout.preferredHeight: AppTheme.iconSizeMd
                                            radius: Math.min(AppTheme.controlRadius, height / 2)
                                            color: AppTheme.accentContainer
                                            border.color: AppTheme.accent
                                            Text { id: typeText; anchors.centerIn: parent; text: ideaCard.idea.type || "其他"; color: AppTheme.accent; font.pixelSize: AppTheme.fontSizeCaption }
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ideaCard.idea.createdAt ? Qt.formatDateTime(new Date(Number(ideaCard.idea.createdAt)), "yyyy/M/d HH:mm") : "旧记录"
                                            color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                                        }
                                    }
                                    Text { Layout.fillWidth: true; text: ideaCard.idea.title || "未命名灵感"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true; wrapMode: Text.Wrap }
                                    Text {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.min(110, Math.max(36, implicitHeight))
                                        text: ideaCard.idea.content || ""
                                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody; lineHeight: AppTheme.lineHeightRelaxed
                                        wrapMode: Text.Wrap; elide: Text.ElideRight
                                    }
                                    DK.Chip {
                                        visible: !!ideaCard.idea.category
                                        text: ideaCard.idea.category || ""
                                        height: AppTheme.iconSizeMd
                                        outlineColor: AppTheme.outline
                                    }
                                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            Layout.fillWidth: true
                                            text: ideaCard.idea.status || "待整理"
                                            color: ideaCard.idea.status === "已采用" ? AppTheme.success : AppTheme.warning
                                            font.pixelSize: AppTheme.fontSizeCaption
                                        }
                                        CompactButton { text: qsTr("编辑"); onClicked: root.editIdea(ideaCard.idea) }
                                        CompactButton {
                                            text: qsTr("删除");
                                            onClicked: {
                                                root.deleteError = ""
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
                RowLayout {
                    visible: root.loadError !== ""
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.loadError
                        color: AppTheme.errorColor
                        font.pixelSize: AppTheme.fontSizeBodySmall
                        wrapMode: Text.Wrap
                    }
                    DK.Button {
                        text: qsTr("重试")
                        onClicked: root.reloadIdeas()
                    }
                }
                Text {
                    visible: root.filteredIdeas.length === 0 && root.loadError === ""
                    Layout.fillWidth: true
                    text: qsTr("没有符合条件的灵感。换个筛选条件，或先记下一条。")
                    color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody; horizontalAlignment: Text.AlignHCenter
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
        background: Rectangle { color: AppTheme.surfaceContainerLow; border.color: AppTheme.outline; radius: AppTheme.panelRadius }
        contentItem: ColumnLayout {
            anchors.margins: AppTheme.spacingLg
            spacing: AppTheme.spacingMd
            Text { text: qsTr("删除灵感"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle2; font.bold: true }
            Text { Layout.fillWidth: true; text: qsTr("确定删除这条灵感？此操作不可恢复。"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody; wrapMode: Text.Wrap }
            Text {
                visible: root.deleteError !== ""
                Layout.fillWidth: true
                text: root.deleteError
                color: AppTheme.errorColor
                font.pixelSize: AppTheme.fontSizeBodySmall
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
                        try {
                            IdeaAPI.remove(root.deletingId)
                            if (root.editingId === root.deletingId) root.resetCapture()
                            deletePopup.close()
                            if (!root.reloadIdeas())
                                root.loadError = qsTr("已删除灵感，但刷新列表失败")
                        } catch (error) {
                            console.warn("Idea delete failed:", error.code, error.message)
                            root.deleteError = ApiUtils.userMessage(error, qsTr("删除灵感失败"), {
                                400: qsTr("无法删除这条灵感"),
                                404: qsTr("灵感已不存在，请刷新列表"),
                                500: qsTr("无法删除灵感，请稍后重试")
                            })
                        }
                    }
                }
            }
        }
    }
}
