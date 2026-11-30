import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    objectName: "outlineChangesPane"
    readonly property int revision: AppController.storyRevision
    property string chapterId: ""
    property var draft: ({ title: "", note: "", sceneId: "", beatId: "", effects: [] })
    property var reviewResult: ({})
    property string selectedEventId: ""
    readonly property var scenes: revision >= 0 ? AppController.scenesForChapter(chapterId) : []
    readonly property var characters: revision >= 0 ? AppController.storyNodes().filter(node => node.type === "character") : []
    readonly property var lore: revision >= 0 ? AppController.storyNodes().filter(node => node.type === "lore") : []
    readonly property var relations: revision >= 0 ? AppController.relationTypes() : []
    readonly property var items: revision >= 0 ? AppController.importantItems() : []
    readonly property var proposals: revision >= 0 ? AppController.changeProposals(chapterId) : []
    readonly property var events: {
        return revision >= 0 ? AppController.storyEvents().filter(event => event.chapterId === chapterId) : []
    }
    readonly property var sceneOptions: [{ id: "", title: "章末 / 未指定场景" }].concat(scenes.map(scene => ({ id: scene.id, title: scene.title })))
    readonly property var beatOptions: {
        const scene = scenes.find(item => item.id === draft.sceneId)
        return [{ id: "", title: "未指定节拍" }].concat(scene ? (scene.beats || []).map(beat => ({ id: beat.id, title: beat.text })) : [])
    }
    readonly property var effectTypes: [
        { type: "character", title: "人物字段" }, { type: "knowledge", title: "认知变化" },
        { type: "character", title: "人物字段" }, { type: "knowledge", title: "认知变化" },
        { type: "relation", title: "关系变化" }, { type: "lore", title: "世界设定" },
        { type: "death", title: "角色故去" }
    ]
    readonly property var characterFields: [
        { key: "state", title: "此刻状态" }, { key: "stage", title: "剧情阶段" },
        { key: "state", title: "此刻状态" }, { key: "stage", title: "剧情阶段" },
        { key: "appearance", title: "外貌" }, { key: "physique", title: "体态" },
        { key: "appearance", title: "外貌" }, { key: "physique", title: "体态" },
        { key: "personality", title: "性格" }, { key: "habits", title: "习惯" },
        { key: "speech", title: "语言" }, { key: "background", title: "背景" },
        { key: "disguise", title: "伪装状态" }
    ]
    readonly property var loreFields: [
        { key: "state", title: "此刻状态" }, { key: "desc", title: "核心概述" },
        { key: "rule", title: "规则与条件" }, { key: "limits", title: "限制 / 代价" }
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
        else if (type === "knowledge") effect = { type, subjectId: characters[0]?.id || "", observerId: "reader", value: "suspect" }
        else if (type === "relation") effect = { type, relationId: relations[0]?.id || "", operation: "change", state: "" }
        else if (type === "lore") effect = { type, loreId: lore[0]?.id || "", field: "state", value: "" }
        else if (type === "item") effect = { type, itemId: items[0]?.id || "", operation: "gain", toCharId: characters[0]?.id || "" }
        else if (type === "capability") effect = { type, charId: characters[0]?.id || "", capabilityId: AppController.characterById(characters[0]?.id || "").capabilityCatalog?.[0]?.id || "", operation: "unlock" }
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
        return (scene ? scene.title : "章末") + (beat ? " · " + beat.text : "")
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
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text { text: "变化记录"; color: DK.Theme.text; font.pixelSize: 14; font.bold: true }
                Text {
                    Layout.fillWidth: true
                    text: "一件剧情事件可影响人物、关系、世界设定等多项内容。候选不改变状态，确认后才从锚点生效。"
                    color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: root.proposals.length + " 待确认"; color: DK.Theme.muted; font.pixelSize: 10 }
                Text { text: root.events.length + " 已确认"; color: DK.Theme.muted; font.pixelSize: 10 }
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: editorContents.implicitHeight + 26
                radius: 6
                color: "#223139"
                border.color: "#48656c"
                ColumnLayout {
                    id: editorContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 13
                    spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: "剧情事件 · 一次确认多项影响"; color: DK.Theme.text; font.pixelSize: 12; font.bold: true }
                DK.Button { text: "清空编辑"; compact: true; onClicked: root.resetDraft() }
            }
            Text {
                Layout.fillWidth: true
                text: "人物、关系、世界设定等可属于同一件事。先存候选不会改变状态；确认时先看前后差异。"
                color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap
            }
            DK.Field {
                objectName: "changeTitleField"
                Layout.fillWidth: true
                label: "事件名称"
                value: root.draft.title || ""
                onEdited: root.updateDraft("title", text)
            }
            DK.Field {
                Layout.fillWidth: true
                label: "事件缘由 / 说明"
                value: root.draft.note || ""
                multiline: true; fieldHeight: 65
                onEdited: root.updateDraft("note", text)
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
                Text { Layout.fillWidth: true; text: "影响项 · " + root.draft.effects.length; color: DK.Theme.text; font.pixelSize: 12; font.bold: true }
                DK.ComboBox { id: effectPicker; Layout.preferredWidth: 160; model: root.effectTypes; textRole: "title" }
                DK.Button {
                    objectName: "changeAddEffect"
                    text: "＋ 添加影响"; compact: true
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
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: (effectRow.index + 1) + ". " + (root.effectTypes.find(item => item.type === effectRow.modelData.type)?.title || "影响")
                            color: DK.Theme.muted; font.pixelSize: 11; font.bold: true
                        }
                        DK.Button { text: "移除"; compact: true; onClicked: root.removeEffect(effectRow.index) }
                    }
                    RowLayout {
                        visible: effectRow.modelData.type === "character" || effectRow.modelData.type === "capability" || effectRow.modelData.type === "death"
                        Layout.fillWidth: true
                        Text { text: "人物"; color: DK.Theme.dim; font.pixelSize: 10 }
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
                        DK.TextField {
                            objectName: "changeEffectValue-" + effectRow.index
                            visible: effectRow.modelData.field !== "disguise"
                            Layout.fillWidth: true
                            text: effectRow.modelData.value === undefined ? "" : String(effectRow.modelData.value)
                            placeholderText: "变化后的值"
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
                    DK.TextField {
                        visible: effectRow.modelData.type === "lore"
                        Layout.fillWidth: true
                        text: effectRow.modelData.value || ""
                        placeholderText: "变化后的设定内容"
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
                        Text { text: "被谁知晓"; color: DK.Theme.dim; font.pixelSize: 10 }
                        DK.ComboBox {
                            Layout.fillWidth: true
                            model: [{ id: "reader", title: "读者" }].concat(root.characters)
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.id === effectRow.modelData.observerId))
                            onActivated: index => root.updateEffect(effectRow.index, "observerId", model[index].id)
                        }
                    }
                    DK.ComboBox {
                        visible: effectRow.modelData.type === "knowledge"
                        Layout.fillWidth: true
                        model: [{ key: "unaware", title: "尚未知情" }, { key: "suspect", title: "开始怀疑" },
                                { key: "knows", title: "已知真相" }, { key: "misinformed", title: "被误导" }]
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
                            model: [{ key: "start", title: "建立" }, { key: "change", title: "改变" }, { key: "end", title: "结束" }]
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.operation))
                            onActivated: index => root.updateEffect(effectRow.index, "operation", model[index].key)
                        }
                    }
                    DK.TextField {
                        visible: effectRow.modelData.type === "relation" && effectRow.modelData.operation !== "end"
                        Layout.fillWidth: true
                        text: effectRow.modelData.state || ""
                        placeholderText: "关系在此刻的状态"
                        onEditingFinished: root.updateEffect(effectRow.index, "state", text)
                    }
                    DK.TextField {
                        visible: effectRow.modelData.type === "relation"
                        Layout.fillWidth: true
                        text: effectRow.modelData.note || ""
                        placeholderText: "本次关系变化说明（可选）"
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
                            model: [{ key: "gain", title: "获得" }, { key: "transfer", title: "转交" },
                                    { key: "lose", title: "遗失" }, { key: "destroy", title: "损毁" }]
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
                            readonly property var capabilities: AppController.characterById(effectRow.modelData.charId).capabilityCatalog || []
                            model: capabilities; textRole: "name"
                            currentIndex: Math.max(0, capabilities.findIndex(item => item.id === effectRow.modelData.capabilityId))
                            onActivated: index => root.updateEffect(effectRow.index, "capabilityId", capabilities[index].id)
                        }
                        DK.ComboBox {
                            Layout.preferredWidth: 110
                            model: [{ key: "unlock", title: "解锁" }, { key: "lock", title: "封锁" }]
                            textRole: "title"
                            currentIndex: Math.max(0, model.findIndex(item => item.key === effectRow.modelData.operation))
                            onActivated: index => root.updateEffect(effectRow.index, "operation", model[index].key)
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                DK.Button {
                    objectName: "changeSaveProposal"
                    text: root.draft.proposalId ? "更新候选" : "存为待确认"
                    compact: true
                    onClicked: {
                        const id = AppController.saveChangeProposal(root.chapterId, root.draft)
                        if (id) root.resetDraft()
                    }
                }
                Item { Layout.fillWidth: true }
                DK.Button {
                    objectName: "changePreview"
                    text: "预览并确认事件 →"; compact: true; primary: true
                    onClicked: {
                        root.reviewResult = AppController.previewChange(root.chapterId, root.draft)
                        if (!root.reviewResult.valid) AppController.notifyUser(root.reviewResult.error || "无法预览")
                    }
                }
            }
            ColumnLayout {
                visible: !!root.reviewResult.valid
                Layout.fillWidth: true
                spacing: 6
                Text { text: "确认预览 · 此位置起生效"; color: DK.Theme.text; font.pixelSize: 12; font.bold: true }
                Repeater {
                    model: root.reviewResult.changes || []
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text { Layout.preferredWidth: 150; text: modelData.label; color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap }
                        Text { Layout.fillWidth: true; text: modelData.before; color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap }
                        Text { text: "→"; color: DK.Theme.dim }
                        Text { Layout.fillWidth: true; text: modelData.after; color: DK.Theme.accentText; font.pixelSize: 10; wrapMode: Text.Wrap }
                    }
                }
                DK.Button {
                    objectName: "changeConfirm"
                    text: "确认此剧情事件"; primary: true; compact: true
                    onClicked: if (AppController.confirmChange(root.chapterId, root.draft)) root.resetDraft()
                }
            }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                visible: root.proposals.length > 0
                implicitHeight: proposalsContents.implicitHeight + 22
                radius: 6; color: "#302e29"; border.color: "#776347"
                ColumnLayout {
                    id: proposalsContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 11; spacing: 8
            Text { text: "待确认变化 · " + root.proposals.length; color: "#f0d9a8"; font.pixelSize: 12; font.bold: true }
            Text { text: "候选不会改写人物状态。"; color: DK.Theme.muted; font.pixelSize: 10 }
            Repeater {
                model: root.proposals
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: modelData.title + " · " + root.locationLabel(modelData)
                        color: DK.Theme.muted; font.pixelSize: 11; elide: Text.ElideRight
                    }
                    DK.Button {
                        objectName: "changeLoadProposal-" + modelData.id
                        text: "载入审查"; compact: true
                        onClicked: {
                            root.draft = Object.assign({}, modelData, { proposalId: modelData.id })
                            root.reviewResult = ({})
                        }
                    }
                    DK.Button { text: "丢弃"; compact: true; onClicked: AppController.discardProposal(root.chapterId, modelData.id) }
                }
            }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: ledgerContents.implicitHeight + 24
                radius: 6; color: "#24322f"; border.color: "#527060"
                ColumnLayout {
                    id: ledgerContents
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 12; spacing: 9
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: "已确认剧情事件"; color: DK.Theme.text; font.pixelSize: 12; font.bold: true }
                Text { text: root.events.length + " 条 · 从这里回看来源与影响"; color: DK.Theme.muted; font.pixelSize: 10 }
            }
            Text {
                visible: root.events.length === 0
                text: "本章没有已确认的变化。"
                color: DK.Theme.dim; font.pixelSize: 11
            }
            Repeater {
                model: root.events
                delegate: Rectangle {
                    id: eventRow
                    required property var modelData
                    property bool expanded: false
                    Layout.fillWidth: true
                    implicitHeight: eventContents.implicitHeight + 20
                    radius: 5
                    color: root.selectedEventId === modelData.id ? "#2b403a" : "#25352f"
                    border.color: root.selectedEventId === modelData.id ? "#83b698" : "#4b6758"
                    ColumnLayout {
                        id: eventContents
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: root.locationLabel(eventRow.modelData) + " · " + (eventRow.modelData.effects || []).length + " 项影响"
                            color: "#9cc7b1"; font.pixelSize: 10
                        }
                        Text {
                            Layout.fillWidth: true
                            text: eventRow.modelData.title || "剧情事件"
                            color: DK.Theme.text; font.pixelSize: 12; font.bold: true; wrapMode: Text.Wrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: eventRow.modelData.note || "已确认的剧情事实"
                            color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                        }
                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredHeight: childrenRect.height
                            spacing: 5
                            Repeater {
                                model: eventRow.modelData.effects || []
                                delegate: DK.Chip {
                                    required property var modelData
                                    text: root.effectTypes.find(item => item.type === modelData.type)?.title || "影响"
                                    height: 21
                                    fontSize: 9
                                    surfaceColor: DK.Theme.successSurface
                                    outlineColor: DK.Theme.mint
                                    textColor: DK.Theme.mint
                                }
                            }
                        }
                        DK.Button {
                            objectName: "eventDiff-" + eventRow.modelData.id
                            text: eventRow.expanded ? "收起前后差异 ▴" : "▸ 查看前后差异"
                            compact: true
                            onClicked: eventRow.expanded = !eventRow.expanded
                        }
                        ColumnLayout {
                            visible: eventRow.expanded
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: eventRow.expanded
                                    ? AppController.eventChanges(root.chapterId, eventRow.modelData.id) : []
                                delegate: RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Text {
                                        Layout.preferredWidth: 115
                                        text: modelData.label
                                        color: DK.Theme.muted; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.before
                                        color: DK.Theme.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                    Text { text: "→"; color: DK.Theme.muted; font.pixelSize: 10 }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.after
                                        color: "#b9dfca"; font.pixelSize: 10; wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#4b6758" }
                        RowLayout {
                            Layout.fillWidth: true
                            Item { Layout.fillWidth: true }
                            DK.Button { text: "↑"; compact: true; onClicked: AppController.moveEvent(root.chapterId, eventRow.modelData.id, -1) }
                            DK.Button { text: "↓"; compact: true; onClicked: AppController.moveEvent(root.chapterId, eventRow.modelData.id, 1) }
                            DK.Button { text: "撤销确认"; compact: true; onClicked: AppController.revokeEvent(root.chapterId, eventRow.modelData.id) }
                        }
                    }
                }
            }
                }
            }
        }
    }
}

