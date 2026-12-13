import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK

Item {
    id: root
    required property var pageModel
    enum DiffView { DiffCollapsed, DiffExpanded }
    objectName: "outlineChangesPane"
    property string chapterId: ""
    property var draft: ({ title: "", note: "", sceneId: "", beatId: "", effects: [] })
    property var reviewResult: ({})
    property string selectedEventId: ""
    readonly property var scenes: root.pageModel.scenesForChapter(chapterId)
    readonly property var storyNodes: root.pageModel.storyNodes()
    readonly property var characters: storyNodes.filter(node => node.type === "character")
    readonly property var lore: storyNodes.filter(node => node.type === "lore")
    readonly property var relations: root.pageModel.relationTypes()
    readonly property var items: root.pageModel.importantItems()
    readonly property var proposals: root.pageModel.changeProposals(chapterId)
    readonly property var events: {
        return root.pageModel.storyEvents().filter(event => event.chapterId === chapterId)
    }
    readonly property var sceneOptions: [{ id: "", title: qsTr("章末 / 未指定场景") }].concat(scenes.map(scene => ({ id: scene.id, title: scene.title })))
    readonly property var beatOptions: {
        const scene = scenes.find(item => item.id === draft.sceneId)
        return [{ id: "", title: qsTr("未指定节拍") }].concat(scene ? (scene.beats || []).map(beat => ({ id: beat.id, title: beat.text })) : [])
    }
    readonly property var effectTypes: [
        { type: "character", title: qsTr("人物字段") }, { type: "knowledge", title: qsTr("认知变化") },
        { type: "relation", title: qsTr("关系变化") }, { type: "lore", title: qsTr("世界设定") },
        { type: "death", title: qsTr("角色故去") }
    ]
    readonly property var characterFields: [
        { key: "state", title: qsTr("此刻状态") }, { key: "stage", title: qsTr("剧情阶段") },
        { key: "appearance", title: qsTr("外貌") }, { key: "physique", title: qsTr("体态") },
        { key: "personality", title: qsTr("性格") }, { key: "habits", title: qsTr("习惯") },
        { key: "speech", title: qsTr("语言") }, { key: "background", title: qsTr("背景") },
        { key: "disguise", title: qsTr("伪装状态") }
    ]
    readonly property var loreFields: [
        { key: "state", title: qsTr("此刻状态") }, { key: "desc", title: qsTr("核心概述") },
        { key: "rule", title: qsTr("规则与条件") }, { key: "limits", title: qsTr("限制 / 代价") }
    ]
    function updateDraft(key, value) {
        draft = Object.assign({}, draft, { [key]: value })
        reviewResult = ({})
    }
    function updateEffect(index, key, value) {
        const list = draft.effects.slice()
        list[index] = Object.assign({}, list[index], { [key]: value })
        draft = Object.assign({}, draft, { effects: list })
        reviewResult = ({})
    }
    function removeEffect(index) {
        const list = draft.effects.slice()
        list.splice(index, 1)
        draft = Object.assign({}, draft, { effects: list })
        reviewResult = ({})
    }
    function addEffect(type) {
        let effect = { type: type }
        if (type === "character") effect = { type, charId: characters[0]?.id || "", field: "state", value: "" }
        else if (type === "knowledge") effect = { type, subjectId: characters[0]?.id || "", observerId: "reader", value: "suspect" }
        else if (type === "relation") effect = { type, relationId: relations[0]?.id || "", operation: "change", state: "" }
        else if (type === "lore") effect = { type, loreId: lore[0]?.id || "", field: "state", value: "" }
        else if (type === "item") effect = { type, itemId: items[0]?.id || "", operation: "gain", toCharId: characters[0]?.id || "" }
        else if (type === "capability") effect = { type, charId: characters[0]?.id || "", capabilityId: root.pageModel.characterById(characters[0]?.id || "").capabilityCatalog?.[0]?.id || "", operation: "unlock" }
        draft = Object.assign({}, draft, { effects: draft.effects.concat([effect]) })
        reviewResult = ({})
    }
    function resetDraft() {
        draft = ({ title: "", note: "", sceneId: "", beatId: "", effects: [] })
        reviewResult = ({})
    }
    function prefillLocation(sceneId, beatId) {
        draft = Object.assign({}, draft, { sceneId: sceneId || "", beatId: beatId || "" })
        reviewResult = ({})
    }
    function showLedger() {
        const flickable = editorScroll.contentItem
        if (flickable)
            flickable.contentY = Math.max(0, flickable.contentHeight - flickable.height)
    }
    function selectEvent(eventId) {
        selectedEventId = eventId
        Qt.callLater(showLedger)
    }
    function locationLabel(entry) {
        const scene = scenes.find(item => item.id === entry.sceneId)
        const beat = scene && (scene.beats || []).find(item => item.id === entry.beatId)
        return scene ? (beat ? qsTr("%1 · %2").arg(scene.title).arg(beat.text) : scene.title) : qsTr("章末")
    }
    onChapterIdChanged: resetDraft()

    DK.ScrollView {
        id: editorScroll
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: AppTheme.spacingMd
            ColumnLayout {
                Layout.fillWidth: true
                spacing: AppTheme.spacingXs
                Text { text: qsTr("变化记录"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("一件剧情事件可影响人物、关系、世界设定等多项内容。候选不改变状态，确认后才从锚点生效。")
                    color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: qsTr("%1 待确认").arg(root.proposals.length); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                Text { text: qsTr("%1 已确认").arg(root.events.length); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: editorContents.implicitHeight + 26
                radius: AppTheme.controlRadius
                color: AppTheme.dataTealContainer
                border.color: AppTheme.dataTeal
                ColumnLayout {
                    id: editorContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 13
                    spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: qsTr("剧情事件 · 一次确认多项影响"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                CompactButton { text: qsTr("清空编辑"); onClicked: root.resetDraft() }
            }
            Text {
                Layout.fillWidth: true
                text: qsTr("人物、关系、世界设定等可属于同一件事。先存候选不会改变状态；确认时先看前后差异。")
                color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
            }
            FieldSingleLine {
                objectName: "changeTitleField"
                Layout.fillWidth: true
                label: "事件名称"
                value: root.draft.title || ""
                onEdited: text => root.updateDraft("title", text)
            }
            FieldMultiLine {
                Layout.fillWidth: true
                label: "事件缘由 / 说明"
                value: root.draft.note || ""
                fieldHeight: 65
                onEdited: text => root.updateDraft("note", text)
            }
            RowLayout {
                Layout.fillWidth: true
                DK.ComboBox {
                    id: scenePicker
                    objectName: "changeScenePicker"
                    Layout.fillWidth: true
                    model: root.sceneOptions; textRole: "title"
                    currentIndex: Math.max(0, root.sceneOptions.findIndex(item => item.id === root.draft.sceneId))
                    onActivated: index => {
                        root.draft = Object.assign({}, root.draft, { sceneId: root.sceneOptions[index].id, beatId: "" })
                        root.reviewResult = ({})
                    }
                }
                DK.ComboBox {
                    id: beatPicker
                    objectName: "changeBeatPicker"
                    Layout.fillWidth: true
                    model: root.beatOptions; textRole: "title"
                    currentIndex: Math.max(0, root.beatOptions.findIndex(item => item.id === root.draft.beatId))
                    onActivated: index => root.updateDraft("beatId", root.beatOptions[index].id)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: qsTr("影响项 · %1").arg(root.draft.effects.length); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                DK.ComboBox { id: effectPicker; Layout.preferredWidth: 160; model: root.effectTypes; textRole: "title" }
                CompactButton {
                    objectName: "changeAddEffect"
                    iconName: "add"; text: qsTr("添加影响");
                    onClicked: root.addEffect(root.effectTypes[effectPicker.currentIndex].type)
                }
            }
            Repeater {
                model: root.draft.effects
                delegate: ColumnLayout {
                    id: effectRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("%1. %2").arg(effectRow.index + 1)
                                .arg(root.effectTypes.find(item => item.type === effectRow.modelData.type)?.title || qsTr("影响"))
                            color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true
                        }
                        CompactButton { text: qsTr("移除"); onClicked: root.removeEffect(effectRow.index) }
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "character" || effectRow.modelData.type === "capability" || effectRow.modelData.type === "death"
                        Layout.fillWidth: true
                        Text { text: qsTr("人物"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                        DK.ComboBox {
                            Layout.fillWidth: true; model: root.characters; textRole: "title"
                            currentIndex: Math.max(0, root.characters.findIndex(item => item.id === effectRow.modelData.charId))
                            onActivated: index => root.updateEffect(effectRow.index, "charId", root.characters[index].id)
                        }
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "character"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.preferredWidth: 138; model: root.characterFields; textRole: "title"
                            currentIndex: Math.max(0, root.characterFields.findIndex(item => item.key === effectRow.modelData.field))
                            onActivated: index => root.updateEffect(effectRow.index, "field", root.characterFields[index].key)
                        }
                        QQC.TextField {
                            objectName: "changeEffectValue-" + effectRow.index
                            visible: effectRow.modelData.field !== "disguise"
                            Layout.fillWidth: true
                            text: effectRow.modelData.value === undefined ? "" : String(effectRow.modelData.value)
                            placeholderText: qsTr("变化后的值")
                            onEditingFinished: root.updateEffect(effectRow.index, "value", text)
                        }
                        DK.ComboBox {
                            visible: effectRow.modelData.field === "disguise"
                            Layout.fillWidth: true
                            model: ["结束伪装", "进入伪装"]
                            currentIndex: effectRow.modelData.value ? 1 : 0
                            onActivated: index => root.updateEffect(effectRow.index, "value", index === 1)
                        }
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "lore"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.fillWidth: true; model: root.lore; textRole: "title"
                            currentIndex: Math.max(0, root.lore.findIndex(item => item.id === effectRow.modelData.loreId))
                            onActivated: index => root.updateEffect(effectRow.index, "loreId", root.lore[index].id)
                        }
                        DK.ComboBox {
                            Layout.preferredWidth: 140; model: root.loreFields; textRole: "title"
                            currentIndex: Math.max(0, root.loreFields.findIndex(item => item.key === effectRow.modelData.field))
                            onActivated: index => root.updateEffect(effectRow.index, "field", root.loreFields[index].key)
                        }
                    }
                    QQC.TextField {
                        visible: effectRow.modelData.type === "lore"
                        Layout.fillWidth: true
                        text: effectRow.modelData.value || ""
                        placeholderText: qsTr("变化后的设定内容")
                        onEditingFinished: root.updateEffect(effectRow.index, "value", text)
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "knowledge"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.fillWidth: true; model: root.characters; textRole: "title"
                            currentIndex: Math.max(0, root.characters.findIndex(item => item.id === effectRow.modelData.subjectId))
                            onActivated: index => root.updateEffect(effectRow.index, "subjectId", root.characters[index].id)
                        }
                        Text { text: qsTr("被谁知晓"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                        DK.ComboBox {
                            Layout.fillWidth: true
                            model: [{ id: "reader", title: qsTr("读者") }].concat(root.characters)
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.id === effectRow.modelData.observerId))
                            onActivated: index => root.updateEffect(effectRow.index, "observerId", model[index].id)
                        }
                    }
                    DK.ComboBox {
                        visible: effectRow.modelData.type === "knowledge"
                        Layout.fillWidth: true
                        model: [{ key: "unaware", title: qsTr("尚未知情") }, { key: "suspect", title: qsTr("开始怀疑") },
                                { key: "knows", title: qsTr("已知真相") }, { key: "misinformed", title: qsTr("被误导") }]
                        textRole: "title"
                        currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.value))
                        onActivated: index => root.updateEffect(effectRow.index, "value", model[index].key)
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "relation"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.fillWidth: true; model: root.relations; textRole: "label"
                            currentIndex: Math.max(0, root.relations.findIndex(item => item.id === effectRow.modelData.relationId))
                            onActivated: index => root.updateEffect(effectRow.index, "relationId", root.relations[index].id)
                        }
                        DK.ComboBox {
                            Layout.preferredWidth: 110
                            model: [{ key: "start", title: qsTr("建立") }, { key: "change", title: qsTr("改变") }, { key: "end", title: qsTr("结束") }]
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.operation))
                            onActivated: index => root.updateEffect(effectRow.index, "operation", model[index].key)
                        }
                    }
                    QQC.TextField {
                        visible: effectRow.modelData.type === "relation" && effectRow.modelData.operation !== "end"
                        Layout.fillWidth: true
                        text: effectRow.modelData.state || ""
                        placeholderText: qsTr("关系在此刻的状态")
                        onEditingFinished: root.updateEffect(effectRow.index, "state", text)
                    }
                    QQC.TextField {
                        visible: effectRow.modelData.type === "relation"
                        Layout.fillWidth: true
                        text: effectRow.modelData.note || ""
                        placeholderText: qsTr("本次关系变化说明（可选）")
                        onEditingFinished: root.updateEffect(effectRow.index, "note", text)
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "item"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.fillWidth: true; model: root.items; textRole: "name"
                            currentIndex: Math.max(0, root.items.findIndex(item => item.id === effectRow.modelData.itemId))
                            onActivated: index => root.updateEffect(effectRow.index, "itemId", root.items[index].id)
                        }
                        DK.ComboBox {
                            Layout.preferredWidth: 110
                            model: [{ key: "gain", title: qsTr("获得") }, { key: "transfer", title: qsTr("转交") },
                                    { key: "lose", title: qsTr("遗失") }, { key: "destroy", title: qsTr("损毁") }]
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.operation))
                            onActivated: index => root.updateEffect(effectRow.index, "operation", model[index].key)
                        }
                    }
                    DK.ComboBox {
                        visible: effectRow.modelData.type === "item" && (effectRow.modelData.operation === "gain" || effectRow.modelData.operation === "transfer")
                        Layout.fillWidth: true; model: root.characters; textRole: "title"
                        currentIndex: Math.max(0, root.characters.findIndex(item => item.id === effectRow.modelData.toCharId))
                        onActivated: index => root.updateEffect(effectRow.index, "toCharId", root.characters[index].id)
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "capability"
                        Layout.fillWidth: true
                        DK.ComboBox {
                            Layout.fillWidth: true
                            readonly property var capabilities: root.pageModel.characterById(effectRow.modelData.charId).capabilityCatalog || []
                            model: capabilities; textRole: "name"
                            currentIndex: Math.max(0, capabilities.findIndex(item => item.id === effectRow.modelData.capabilityId))
                            onActivated: index => root.updateEffect(effectRow.index, "capabilityId", capabilities[index].id)
                        }
                        DK.ComboBox {
                            Layout.preferredWidth: 110
                            model: [{ key: "unlock", title: qsTr("解锁") }, { key: "lock", title: qsTr("封锁") }]
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.operation))
                            onActivated: index => root.updateEffect(effectRow.index, "operation", model[index].key)
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                CompactButton {
                    objectName: "changeSaveProposal"
                    text: root.draft.proposalId ? qsTr("更新候选") : qsTr("存为待确认")
                    onClicked: {
                        const id = root.pageModel.saveChangeProposal(root.chapterId, root.draft)
                        if (id) root.resetDraft()
                    }
                }
                Item { Layout.fillWidth: true }
                CompactButton {
                    objectName: "changePreview"
                    iconName: "chevronRight"; iconOnRight: true; text: qsTr("预览并确认事件"); primary: true
                    onClicked: {
                        root.reviewResult = root.pageModel.previewChange(root.chapterId, root.draft)
                        if (!root.reviewResult.valid) UiState.notifyUser(root.reviewResult.error || "无法预览")
                    }
                }
            }
            ColumnLayout {
                visible: !!root.reviewResult.valid
                Layout.fillWidth: true
                spacing: 6
                Text { text: qsTr("确认预览 · 此位置起生效"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                Repeater {
                    model: root.reviewResult.changes || []
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text { Layout.preferredWidth: 150; text: modelData.label; color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                        Text { Layout.fillWidth: true; text: modelData.before; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                        DK.Icon { name: "chevronRight"; color: AppTheme.textTertiary; size: AppTheme.iconSizeXs }
                        Text { Layout.fillWidth: true; text: modelData.after; color: AppTheme.accent; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap }
                    }
                }
                CompactButton {
                    objectName: "changeConfirm"
                    text: qsTr("确认此剧情事件"); primary: true;
                    onClicked: if (root.pageModel.confirmChange(root.chapterId, root.draft)) root.resetDraft()
                }
            }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                visible: root.proposals.length > 0
                implicitHeight: proposalsContents.implicitHeight + 22
                radius: AppTheme.controlRadius; color: AppTheme.warningContainer; border.color: AppTheme.warning
                ColumnLayout {
                    id: proposalsContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 11; spacing: AppTheme.spacingSm
            Text { text: qsTr("待确认变化 · %1").arg(root.proposals.length); color: AppTheme.warning; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
            Text { text: qsTr("候选不会改写人物状态。"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
            Repeater {
                model: root.proposals
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("%1 · %2").arg(modelData.title).arg(root.locationLabel(modelData))
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; elide: Text.ElideRight
                    }
                    CompactButton {
                        objectName: "changeLoadProposal-" + modelData.id
                        text: qsTr("载入审查");
                        onClicked: {
                            root.draft = Object.assign({}, modelData, { proposalId: modelData.id })
                            root.reviewResult = ({})
                        }
                    }
                    CompactButton { text: qsTr("丢弃"); onClicked: root.pageModel.discardProposal(root.chapterId, modelData.id) }
                }
            }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: ledgerContents.implicitHeight + 24
                radius: AppTheme.controlRadius; color: AppTheme.successContainer; border.color: AppTheme.success
                ColumnLayout {
                    id: ledgerContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: AppTheme.spacingMd; spacing: 9
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: qsTr("已确认剧情事件"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true }
                Text { text: qsTr("%1 条 · 从这里回看来源与影响").arg(root.events.length); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
            }
            Text {
                visible: root.events.length === 0
                text: qsTr("本章没有已确认的变化。")
                color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeBodySmall
            }
            Repeater {
                model: root.events
                delegate: Rectangle {
                    id: eventRow
                    required property var modelData
                    property int diffView: OutlineChangesPane.DiffCollapsed
                    Layout.fillWidth: true
                    implicitHeight: eventContents.implicitHeight + 20
                    radius: AppTheme.controlRadius
                    color: root.selectedEventId === modelData.id ? AppTheme.successContainer : AppTheme.surfaceContainer
                    border.color: root.selectedEventId === modelData.id ? AppTheme.success : AppTheme.outlineVariant
                    ColumnLayout {
                        id: eventContents
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("%1 · %2 项影响").arg(root.locationLabel(eventRow.modelData))
                                .arg((eventRow.modelData.effects || []).length)
                            color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption
                        }
                        Text {
                            Layout.fillWidth: true
                            text: eventRow.modelData.title || qsTr("剧情事件")
                            color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBody; font.bold: true; wrapMode: Text.Wrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: eventRow.modelData.note || qsTr("已确认的剧情事实")
                            color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                        }
                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredHeight: childrenRect.height
                            spacing: 5
                            Repeater {
                                model: eventRow.modelData.effects || []
                                delegate: DK.Chip {
                                    required property var modelData
                                    text: root.effectTypes.find(item => item.type === modelData.type)?.title || qsTr("影响")
                                    height: 21
                                    fontSize: 9
                                    backgroundColor: AppTheme.successContainer
                                    borderColor: AppTheme.success
                                    contentColor: AppTheme.success
                                }
                            }
                        }
                        CompactButton {
                            objectName: "eventDiff-" + eventRow.modelData.id
                            iconName: eventRow.diffView === OutlineChangesPane.DiffExpanded ? "chevronUp" : "chevronRight"
                            text: eventRow.diffView === OutlineChangesPane.DiffExpanded
                                  ? qsTr("收起前后差异") : qsTr("查看前后差异")
                            onClicked: eventRow.diffView = eventRow.diffView === OutlineChangesPane.DiffCollapsed
                                       ? OutlineChangesPane.DiffExpanded : OutlineChangesPane.DiffCollapsed
                        }
                        ColumnLayout {
                            visible: eventRow.diffView === OutlineChangesPane.DiffExpanded
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: eventRow.diffView === OutlineChangesPane.DiffExpanded
                                    ? root.pageModel.eventChanges(root.chapterId, eventRow.modelData.id) : []
                                delegate: RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: AppTheme.spacingSm
                                    Text {
                                        Layout.preferredWidth: 115
                                        text: modelData.label
                                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.before
                                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                    DK.Icon { name: "chevronRight"; color: AppTheme.textSecondary; size: AppTheme.iconSizeXs }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.after
                                        color: AppTheme.dataGreen; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                        RowLayout {
                            Layout.fillWidth: true
                            Item { Layout.fillWidth: true }
                            CompactButton { iconName: "up"; onClicked: root.pageModel.moveEvent(root.chapterId, eventRow.modelData.id, -1) }
                            CompactButton { iconName: "down"; onClicked: root.pageModel.moveEvent(root.chapterId, eventRow.modelData.id, 1) }
                            CompactButton { text: qsTr("撤销确认"); onClicked: root.pageModel.revokeEvent(root.chapterId, eventRow.modelData.id) }
                        }
                    }
                }
            }
                }
            }
        }
    }
}

