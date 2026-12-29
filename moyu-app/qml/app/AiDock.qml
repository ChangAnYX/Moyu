import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import QtQuick.Templates as T
import QtQuick.Dialogs as Dialogs
import MoyuApp
import DesignKit as DK
import "../presentation/WorkspaceProjection.js" as Projection
import "../api/Utils.js" as ApiUtils

Rectangle {
    id: root
    property var editorPage: null
    property var projectRow: ({})
    property var volumeRows: []
    property var chapterRows: []
    property var sceneRows: []
    property var personaRows: []
    property var loreRows: []
    property var sessions: []
    property string activeSessionId: ""
    property string sessionProjectId: ""
    property string loadError: ""
    property string saveError: ""
    property bool syncingReferences: false
    property string activeRequestId: ""
    readonly property var aiProviders: ChatController.providers

    readonly property var currentObject: Projection.currentObjectReference({
        module: UiState.module, outlineTier: UiState.outlineTier,
        volumeId: UiState.outlineVolumeId, chapterId: UiState.selectedChapterId,
        settingTab: UiState.settingTab, loreId: UiState.settingLoreId,
        characterId: UiState.selectedCharacterId }, {
        project: projectRow, volumes: volumeRows, chapters: chapterRows,
        personas: personaRows, lore: loreRows })
    readonly property int referenceWordCount: Projection.referenceWordCount(
        projectRow.ai_rules || "",
        Projection.referenceCatalog(projectRow, volumeRows, chapterRows,
            sceneRows, personaRows, loreRows), UiState.aiReferenceIds)
    readonly property var activeSession: sessions.find(row => row.id === activeSessionId) || null
    readonly property var selectedReferences: Projection.referenceCatalog(projectRow, volumeRows,
        chapterRows, sceneRows, personaRows, loreRows).filter(row =>
            UiState.aiReferenceIds.includes(row.id))
    readonly property var currentTarget: targetSnapshot()

    function restoreProjectSessions() {
        const projectId = UiState.currentProjectId
        sessionProjectId = projectId
        let loaded = []
        try {
            loaded = ChatController.sessions(projectId).map(row => {
                const transcriptResponse = ChatController.readTranscript(row.transcriptPath)
                const transcript = transcriptResponse && transcriptResponse.code === 200
                    ? transcriptResponse.data : null
                return Object.assign({}, row, transcript || {}, {
                    id: row.id, projectId: projectId,
                    messages: transcript && transcript.messages ? transcript.messages : []
                })
            })
        } catch (error) { loaded = [] }
        sessions = loaded.length ? loaded : (UiState.aiSessionsByProject[projectId] || []).slice()
        const savedId = UiState.aiActiveSessionByProject[projectId] || ""
        activeSessionId = ""
        if (sessions.length)
            chooseSession(sessions.some(row => row.id === savedId) ? savedId : sessions[0].id)
        else
            newSession()
    }
    function persistProjectSessions() {
        const projectId = sessionProjectId
        if (!projectId) return
        UiState.aiSessionsByProject = Object.assign({}, UiState.aiSessionsByProject,
            { [projectId]: sessions.slice() })
        UiState.aiActiveSessionByProject = Object.assign({}, UiState.aiActiveSessionByProject,
            { [projectId]: activeSessionId })
        for (const row of sessions) {
            const transcriptPath = row.transcriptPath || ("sessions/" + projectId + "/" + row.id + ".json")
            ChatController.saveTranscript(transcriptPath, { schemaVersion: 1,
                sessionId: row.id, projectId: projectId, messages: row.messages || [],
                references: row.references || [], attachments: row.attachments || [],
                applyMode: row.applyMode || "approval" })
            ChatController.saveSession({ id: row.id, projectId: projectId,
                title: row.title || "", providerId: row.providerId || null,
                modelName: row.modelName || "", transcriptPath: transcriptPath,
                messageCount: (row.messages || []).length,
                lastMessageAtMs: (row.messages || []).length
                    ? row.messages[row.messages.length - 1].createdAt : null,
                status: row.status || "active", parentSessionId: row.parentSessionId || null,
                createdAtMs: row.createdAt || Date.now(), updatedAtMs: Date.now() })
        }
    }

    function reload() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            projectRow = EntityAPI.get("projects", UiState.currentProjectId)
            volumeRows = EntityAPI.listAll("volumes", { scope: scope, filters: active }).rows
            chapterRows = EntityAPI.listAll("chapters", { scope: scope, filters: active }).rows
            sceneRows = EntityAPI.listAll("scenes", { scope: scope, filters: active }).rows
            personaRows = EntityAPI.listAll("personas", { scope: scope, filters: active }).rows
            loreRows = EntityAPI.listAll("lore_entries", { scope: scope, filters: active }).rows
            loadError = ""
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载 AI 参考资料失败"))
        }
    }
    function changeSession(values) {
        const index = sessions.findIndex(row => row.id === activeSessionId)
        if (index < 0) return
        const next = sessions.slice()
        next[index] = Object.assign({}, next[index], values)
        sessions = next
        persistProjectSessions()
    }
    function newSession() {
        if (!UiState.currentProjectId) return
        const id = String(Date.now()) + "-" + String(Math.random()).slice(2)
        const row = { id: id, title: qsTr("\u751f\u6210\u4e2d"), messages: [],
            references: [], attachments: [], applyMode: "approval" }
        sessions = [row].concat(sessions)
        chooseSession(id)
    }
    function chooseSession(id) {
        const row = sessions.find(item => item.id === id)
        if (!row) return
        activeSessionId = id
        persistProjectSessions()
        syncingReferences = true
        UiState.aiReferenceIds = (row.references || []).slice()
        syncingReferences = false
        composer.text = ""
        historyPopup.close()
    }
    function removeSession(id) {
        try { ChatController.removeSession(id) } catch (error) {}
        sessions = sessions.filter(row => row.id !== id)
        if (activeSessionId === id) {
            activeSessionId = ""
            if (sessions.length) chooseSession(sessions[0].id)
            else newSession()
        }
        persistProjectSessions()
    }
    function branchFromMessage(messageId) {
        if (!activeSession) return
        const source = activeSession
        const index = source.messages.findIndex(item => item.id === messageId)
        if (index < 0) return
        const id = String(Date.now()) + "-branch-" + String(Math.random()).slice(2)
        sessions = [{
            id: id, title: qsTr("分支：") + source.title,
            messages: source.messages.slice(0, index + 1).map(item => Object.assign({}, item)),
            references: (source.references || []).slice(),
            attachments: (source.attachments || []).slice(),
            applyMode: source.applyMode || "approval"
        }].concat(sessions)
        chooseSession(id)
    }
    function addExternalFile(url) {
        if (!activeSession) return
        const value = String(url)
        const name = decodeURIComponent(value.split("/").pop() || qsTr("外部文件"))
        const files = (activeSession.attachments || []).slice()
        if (files.some(file => file.url === value)) return
        files.push({ url: value, name: name })
        changeSession({ attachments: files })
    }
    function removeExternalFile(url) {
        if (!activeSession) return
        changeSession({ attachments: activeSession.attachments.filter(file => file.url !== url) })
    }
    function targetSnapshot() {
        const projectId = UiState.currentProjectId
        if (!projectId) return null
        if (UiState.module === "project")
            return { projectId: projectId, entity: "projects", id: projectId,
                field: "synopsis", label: currentObject.title }
        if (UiState.module === "setting" && UiState.settingTab === UiState.settingLore
                && UiState.settingLoreId)
            return { projectId: projectId, entity: "lore_entries", id: UiState.settingLoreId,
                field: "description", label: currentObject.title }
        if (UiState.module === "setting" && UiState.settingTab === UiState.settingCharacters
                && UiState.selectedCharacterId)
            return { projectId: projectId, entity: "personas", id: UiState.selectedCharacterId,
                field: "summary_text", label: currentObject.title }
        if (UiState.module === "outline" && UiState.outlineTier === 0)
            return { projectId: projectId, entity: "projects", id: projectId,
                field: "master_outline", label: currentObject.title }
        if (UiState.module === "outline" && UiState.outlineTier === 1 && UiState.outlineVolumeId)
            return { projectId: projectId, entity: "volumes", id: UiState.outlineVolumeId,
                field: "outline_text", label: currentObject.title }
        if (UiState.module === "outline" && UiState.outlineTier === 2 && UiState.selectedChapterId)
            return { projectId: projectId, entity: "chapters", id: UiState.selectedChapterId,
                field: "summary", label: currentObject.title }
        if (UiState.module === "chapter" && UiState.selectedChapterId)
            return { projectId: projectId, entity: "chapters", id: UiState.selectedChapterId,
                field: "body", label: currentObject.title }
        return null
    }
    function sendMessage() {
        const value = composer.text.trim()
        if (!activeSession || !value) return
        const provider = aiProviders.find(row => row.id === activeSession.providerId)
            || aiProviders.find(row => row.isDefault) || aiProviders[0]
        if (!provider) { UiState.notifyUser(qsTr("\u8bf7\u5148\u5728\u5e94\u7528\u8bbe\u7f6e\u4e2d\u914d\u7f6e AI \u670d\u52a1")); return }
        const messages = activeSession.messages.slice()
        messages.push({ id: String(Date.now()) + "-" + messages.length,
            role: "user", text: value, target: targetSnapshot(),
            applyMode: activeSession.applyMode || "approval",
            references: (activeSession.references || []).slice(),
            attachments: (activeSession.attachments || []).map(file => file.name),
            createdAt: Date.now(), status: qsTr("\u53d1\u9001\u4e2d") })
        const replyId = String(Date.now()) + "-reply"
        messages.push({ id: replyId, role: "assistant", text: "", status: qsTr("\u751f\u6210\u4e2d"),
            providerId: provider.id, modelName: provider.selectedModel, createdAt: Date.now() })
        changeSession({ messages: messages, providerId: provider.id, modelName: provider.selectedModel,
            title: activeSession.title === qsTr("\u65b0\u4f1a\u8bdd") ? value.slice(0, 28) : activeSession.title })
        const requestMessages = messages.filter(item => item.role === "user" || item.role === "assistant")
            .filter(item => item.id !== replyId)
            .map(item => ({ role: item.role, content: item.text || "" }))
        activeRequestId = ChatController.sendMessage(provider.id, provider.selectedModel, requestMessages)
        composer.text = ""
    }
    function updateAssistantText(requestId, text, done) {
        if (requestId !== activeRequestId || !activeSession) return
        const next = activeSession.messages.slice()
        const index = next.length - 1
        if (index < 0 || next[index].role !== "assistant") return
        next[index] = Object.assign({}, next[index], { text: (next[index].text || "") + (text || ""),
            status: done ? qsTr("\u5b8c\u6210") : qsTr("\u751f\u6210\u4e2d") })
        changeSession({ messages: next })
        if (done) activeRequestId = ""
    }
    function formatMessageTime(timestamp) {
        if (!timestamp) return ""
        return Qt.formatTime(new Date(timestamp), "hh:mm")
    }

    Component.onCompleted: {
        reload()
        if (UiState.currentProjectId) restoreProjectSessions()
    }
    onSessionsChanged: Qt.callLater(function() {
        messageScroll.contentY = Math.max(0, messageScroll.contentHeight - messageScroll.height)
    })
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() {
            root.sessions = []
            root.activeSessionId = ""
            Qt.callLater(function() {
                root.reload()
                root.restoreProjectSessions()
            })
        }
        function onAiReferenceIdsChanged() {
            if (!root.syncingReferences && root.sessionProjectId === UiState.currentProjectId
                    && root.activeSession)
                root.changeSession({ references: UiState.aiReferenceIds.slice() })
        }
    }
    Connections {
        target: ChatController
        function onAssistantChunk(requestId, text) { root.updateAssistantText(requestId, text, false) }
        function onAssistantFinished(requestId, text) {
            if (requestId !== root.activeRequestId || !root.activeSession) return
            const next = root.activeSession.messages.slice()
            if (next.length && next[next.length - 1].role === "assistant")
                next[next.length - 1] = Object.assign({}, next[next.length - 1], { status: qsTr("\u5b8c\u6210") })
            root.changeSession({ messages: next })
            root.activeRequestId = ""
        }
        function onRequestFailed(requestId, code, message) {
            if (requestId !== root.activeRequestId || !root.activeSession) return
            const next = root.activeSession.messages.slice()
            if (next.length && next[next.length - 1].role === "assistant")
                next[next.length - 1] = Object.assign({}, next[next.length - 1],
                    { status: qsTr("\u5b8c\u6210"), errorCode: code, error: message })
            root.changeSession({ messages: next })
            root.activeRequestId = ""
            UiState.notifyUser(message || qsTr("AI \u751f\u6210\u4e2d?"))
        }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (["projects", "volumes", "chapters", "scenes", "personas", "lore_entries"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.reload()
        }
    }
    color: AppTheme.surfaceContainerLowest
    border.width: 0
    Rectangle {
        width: 1
        height: parent.height
        color: AppTheme.outlineVariant
        anchors.left: parent.left
    }

    Dialogs.FileDialog {
        id: filePicker
        title: qsTr("选择本次会话的外部文件")
        fileMode: Dialogs.FileDialog.OpenFiles
        nameFilters: [qsTr("文本文件 (*.txt *.md *.markdown *.csv *.json *.yaml *.yml *.xml *.html *.log *.rst)")]
        onAccepted: {
            for (const url of selectedFiles)
                root.addExternalFile(url)
        }
    }
    DK.Menu {
        id: addContextPopup
            parent: root

            function updatePosition() {
                const p = aiReferencePicker.mapToItem(root, 0, 0)
                x = p.x
                y = p.y - height -2
            }

            onAboutToShow: updatePosition()
            onHeightChanged: {
                if (visible)
                    updatePosition()
            }
        DK.MenuItem {
            text: qsTr("添加项目资料")
            onTriggered: UiState.requestReferenceDialog()
        }
        DK.MenuItem {
            text: qsTr("添加外部资料")
            onTriggered: filePicker.open()
        }
    }
    DK.Popup {
        id: historyPopup
        parent: root
        x: 12
        y: 52
        width: root.width - 24
        height: Math.min(390, root.height - 70)
        padding: 12
        background: Rectangle {
            color: AppTheme.surfaceContainer
            radius: AppTheme.panelRadius
            border.color: AppTheme.outlineVariant
        }
        ColumnLayout {
            anchors.fill: parent
            spacing: AppTheme.spacingSm
            Text {
                text: qsTr("本次运行中的会话")
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeBodySmall
                font.bold: true
            }
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: historyItems.implicitHeight
                Column {
                    id: historyItems
                    width: parent.width
                    spacing: AppTheme.spacingXs
                    Repeater {
                        model: root.sessions
                        delegate: RowLayout {
                            required property var modelData
                            width: historyItems.width
                            CompactButton {
                                Layout.fillWidth: true
                    text: modelData.title + (modelData.status === "archived" ? qsTr("（已归档）") : "")
                                primary: modelData.id === root.activeSessionId
                                onClicked: root.chooseSession(modelData.id)
                            }
                            CompactButton {
                                text: qsTr("删除")
                                onClicked: root.removeSession(modelData.id)
                            }
                            CompactButton {
                                text: modelData.status === "archived" ? qsTr("恢复") : qsTr("归档")
                                onClicked: {
                                    ChatController.archiveSession(modelData.id, modelData.status !== "archived")
                                    root.restoreProjectSessions()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.spacingMd
        spacing: AppTheme.spacingMd
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.currentObject.title
                color: AppTheme.accent
                font.pixelSize: AppTheme.fontSizeTitle4
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: root.activeSession ? root.activeSession.title : qsTr("新会话")
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeMicro
                elide: Text.ElideRight
            }
            // CompactButton { text: qsTr("历史"); onClicked: historyPopup.open() }
            // CompactButton { text: qsTr("新会话"); onClicked: root.newSession() }

            CompactButton {
                iconName : "equalizer"
                backgroundColor: AppTheme.transparent
                borderWidth: 0
            }
        }

        Text {
            visible: root.loadError !== "" || root.saveError !== ""
            Layout.fillWidth: true
            text: root.saveError || root.loadError
            color: AppTheme.errorColor
            wrapMode: Text.Wrap
        }

        Flickable {
                id: messageScroll
                clip: true
                Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                contentWidth: width
                contentHeight: height
                T.ScrollBar.vertical: DK.ScrollBar {}
                Column {
                    id: messageColumn
                    width: messageScroll.width
                    spacing: AppTheme.spacingMd
                    Text {
                        visible: !root.activeSession || root.activeSession.messages.length === 0
                        width: parent.width
                        color: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeBodySmall
                        wrapMode: Text.Wrap
                    }
                    Repeater {
                        model: root.activeSession ? root.activeSession.messages : []

                        delegate: Item {
                            id: messageRow

                            required property var modelData

                            width: messageColumn.width
                            height: messageLayout.implicitHeight

                            // 根据文本长度计算气泡宽度
                            TextMetrics {
                                id: messageMetrics
                                text: messageRow.modelData.text || ""
                                font: messageBody.font
                            }

                            ColumnLayout {
                                id: messageLayout
                                width: parent.width
                                spacing: AppTheme.spacingXs

                                // ==============================
                                // 消息气泡：只显示文字
                                // ==============================
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    // 用户消息前面留空，实现右对齐
                                    Item {
                                        visible: messageRow.modelData.role === "user"
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        id: bubble

                                        Layout.preferredWidth: Math.min(
                                            messageRow.width * 0.8,
                                            Math.max(48,
                                                messageMetrics.advanceWidth + AppTheme.spacingMd * 2)
                                        )
                                        Layout.minimumWidth: Math.min(48, messageRow.width * 0.8)
                                        Layout.maximumWidth: messageRow.width * 0.8

                                        implicitHeight: messageBody.contentHeight
                                                        + AppTheme.spacingMd * 2

                                        radius: AppTheme.panelRadius

                                        color: messageRow.modelData.role === "user"
                                               ? AppTheme.surfaceContainerHighest
                                               : AppTheme.transparent

                                        TextEdit {
                                            id: messageBody

                                            anchors.fill: parent
                                            anchors.margins: AppTheme.spacingMd

                                            text: messageRow.modelData.text || ""

                                            readOnly: true
                                            selectByMouse: true
                                            wrapMode: TextEdit.Wrap

                                            color: AppTheme.textPrimary
                                            font.pixelSize: AppTheme.fontSizeBodySmall
                                        }
                                    }

                                    // AI 消息后面留空，实现左对齐
                                    Item {
                                        visible: messageRow.modelData.role !== "user"
                                        Layout.fillWidth: true
                                    }
                                }

                                // ==============================
                                // 消息底部：状态 + 操作按钮
                                // ==============================
                                // ==============================
                                // 消息底栏
                                // ==============================

                                // AI：状态 → 按钮 → 时间，左对齐
                                RowLayout {
                                    visible: messageRow.modelData.role !== "user"
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingXs

                                    CompactButton {
                                        text: qsTr("复制")
                                        onClicked: {
                                            messageBody.selectAll()
                                            messageBody.copy()
                                            messageBody.deselect()
                                            UiState.notifyUser(qsTr("消息已复制"))
                                        }
                                    }

                                    CompactButton {
                                        text: qsTr("分支到新聊天")
                                        onClicked: root.branchFromMessage(messageRow.modelData.id)
                                    }
                                    Text {
                                        visible: !!messageRow.modelData.status
                                        text: messageRow.modelData.status || ""
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                    }
                                    Text {
                                        text: root.formatMessageTime(messageRow.modelData.createdAt)
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }
                                }

                                // User：时间 → 按钮 → 状态，右对齐
                                RowLayout {
                                    visible: messageRow.modelData.role === "user"
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingXs

                                    Item {
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: !!messageRow.modelData.status
                                        text: messageRow.modelData.status || ""
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                    }
                                    Text {
                                        text: root.formatMessageTime(messageRow.modelData.createdAt)
                                        color: AppTheme.textTertiary
                                        font.pixelSize: AppTheme.fontSizeMicro
                                    }
                                    CompactButton {
                                        text: qsTr("复制")
                                        onClicked: {
                                            messageBody.selectAll()
                                            messageBody.copy()
                                            messageBody.deselect()
                                            UiState.notifyUser(qsTr("消息已复制"))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: 132
            color: AppTheme.surfaceContainerHigh
            RowLayout {
                id: referencePaper
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: AppTheme.spacingSm
                spacing: AppTheme.spacingXs

                Flow {
                    Layout.fillWidth: true
                    spacing: AppTheme.spacingXs
                    Repeater {
                        model: root.selectedReferences.slice(0, 3)
                        delegate: Rectangle {
                            id: selectedReferenceChip
                            required property var modelData
                            width: Math.min(root.width - AppTheme.spacingMd * 2,
                                            selectedReferenceLabel.implicitWidth + AppTheme.spacingMd * 2)
                            height: 26
                            radius: AppTheme.radiusSm
                            color: AppTheme.surfaceContainerHighest
                            border.color: AppTheme.accent
                            Text {
                                id: selectedReferenceLabel
                                anchors.centerIn: parent
                                width: parent.width - AppTheme.spacingMd * 2
                                text: selectedReferenceChip.modelData.title
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeMicro
                                elide: Text.ElideRight
                            }
                        }
                    }
                    Rectangle {
                        visible: root.selectedReferences.length > 3
                        width: moreReferencesLabel.implicitWidth + AppTheme.spacingMd * 2
                        height: 26
                        radius: AppTheme.radiusSm
                        color: AppTheme.surfaceContainerHigh
                        Text {
                            id: moreReferencesLabel
                            anchors.centerIn: parent
                            text: qsTr("另有 %1 项").arg(root.selectedReferences.length - 3)
                            color: AppTheme.textSecondary
                            font.pixelSize: AppTheme.fontSizeMicro
                        }
                    }
                }
                Flow {
                    visible: root.activeSession && root.activeSession.attachments.length > 0
                    Layout.fillWidth: true
                    spacing: AppTheme.spacingXs
                    Repeater {
                        model: root.activeSession ? root.activeSession.attachments : []
                        delegate: CompactButton {
                            required property var modelData
                            text: modelData.name + " ×"
                            onClicked: root.removeExternalFile(modelData.url)
                        }
                    }
                }

            }
            DK.TextArea {
                id: composer
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: referencePaper.bottom
                anchors.bottom: composerActions.top
                anchors.margins: AppTheme.spacingSm
                placeholderText: qsTr("询问、讨论，或说明希望如何修改当前对象…")
                color: AppTheme.textPrimary
                placeholderTextColor: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeBodySmall
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                background: Item {}
            }
            RowLayout {
                id: composerActions
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: AppTheme.spacingSm
                spacing: AppTheme.spacingXs
                CompactButton {
                    id: aiReferencePicker
                    objectName: "aiReferencePicker"
                    iconName: "add"
                    implicitWidth: 35
                    implicitHeight: 35
                    onClicked: {
                        addContextPopup.open()
                        addContextPopup.updatePosition()
                    }
                }

                DK.ComboBox {
                    id: applyModePicker
                    Layout.preferredWidth: 100
                    popupOpensUpward: true
                    implicitHeight: 35
                    model: [qsTr("请求批准"), qsTr("直接修改")]
                    currentIndex: root.activeSession && root.activeSession.applyMode === "direct" ? 1 : 0
                    enabled: !!root.activeSession
                    onActivated: function(index) {
                        if (root.activeSession)
                            root.changeSession({ applyMode: index === 1 ? "direct" : "approval" })
                    }
                }
                Item { Layout.fillWidth: true }
                DK.Button {
                    text: qsTr("切换模型")
                    implicitHeight: 35
                    onClicked: modelPopup.open()
                }
                DK.Button {
                    text: qsTr("发送")
                    primary: true
                    implicitHeight: 35
                    enabled: composer.text.trim().length > 0
                    onClicked: root.sendMessage()
                }
            }
        }
    }
    DK.Popup {
        id: modelPopup
        parent: root
        x: root.width - width - 12
        y: root.height - height - 52
        width: Math.min(320, root.width - 24)
        height: Math.min(260, modelList.contentHeight + 24)
        padding: 12
        background: Rectangle { color: AppTheme.surfaceContainer; radius: AppTheme.panelRadius; border.color: AppTheme.outlineVariant }
        ListView {
            id: modelList
            anchors.fill: parent
            model: root.aiProviders
            delegate: QQC.ItemDelegate {
                width: modelList.width
                text: modelData.vendorName + " · " + modelData.selectedModel
                onClicked: {
                    if (root.activeSession)
                        root.changeSession({ providerId: modelData.id, modelName: modelData.selectedModel })
                    modelPopup.close()
                }
            }
        }
    }
}

