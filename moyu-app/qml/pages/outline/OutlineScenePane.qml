import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK

Item {
    id: root
    required property var pageModel
    enum ReferenceView { ReferencesCollapsed, ReferencesExpanded }
    objectName: "outlineScenePane"
    property string chapterId: ""
    signal recordChange(string sceneId, string beatId)
    signal openChange(string eventId)
    property var scenes: root.pageModel.scenesForChapter(chapterId)
    property string selectedSceneId: ""
    readonly property var scene: scenes.find(item => item.id === selectedSceneId) || null
    readonly property var characters: scene
        ? root.pageModel.sceneCastChoices(chapterId, selectedSceneId) : []
    readonly property var relations: root.pageModel.relationTypes()
    readonly property var chapterEvents: chapterId
        ? root.pageModel.storyEvents().filter(event => event.chapterId === chapterId) : []
    readonly property var sceneEvents: scene
        ? chapterEvents.filter(event => event.sceneId === selectedSceneId) : []
    readonly property var sceneEventCounts: {
        const counts = ({})
        for (const event of chapterEvents)
            counts[event.sceneId] = (counts[event.sceneId] || 0) + 1
        return counts
    }
    function ensureSceneSelection() {
        if (!scenes.some(item => item.id === selectedSceneId))
            selectedSceneId = scenes.length ? scenes[0].id : ""
    }
    onChapterIdChanged: Qt.callLater(root.ensureSceneSelection)
    onScenesChanged: Qt.callLater(root.ensureSceneSelection)

    ColumnLayout {
        anchors.fill: parent
        spacing: AppTheme.spacingMd
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text { text: qsTr("场景编排"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle3; font.bold: true }
            Text {
                Layout.fillWidth: true
                text: qsTr("按故事顺序安排登场、互动和节拍；左侧是场景线，不是人物变化记录。")
                color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: AppTheme.spacingMd
        ColumnLayout {
            objectName: "sceneOrderPane"
            Layout.preferredWidth: Math.max(155, root.width * 0.27)
            Layout.fillWidth: false
            Layout.minimumWidth: 0
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            spacing: 7
            ListView {
                id: sceneList
                objectName: "sceneTimelineList"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Math.max(0, root.height - 115))
                clip: true; spacing: AppTheme.spacingSm
                model: root.scenes
                delegate: Item {
                    required property var modelData
                    required property int index
                    width: sceneList.width
                    height: 72
                    readonly property bool selected: root.selectedSceneId === modelData.id
                    DK.TimelineNode {
                        x: 3; y: 18; width: 10; height: parent.height + sceneList.spacing + 5
                        markerDiameter: 10
                        markerOffset: 0
                        trackStart: 5
                        showTrack: index < root.scenes.length - 1
                        filled: true
                        active: parent.selected
                        activeColor: AppTheme.success
                        inactiveColor: AppTheme.surfaceContainer
                        markerBorderWidth: active ? 1 : 2
                    }
                    Rectangle {
                        x: 20; y: 0; width: parent.width - 20; height: 72
                        radius: AppTheme.controlRadius
                        color: parent.selected ? AppTheme.accentContainer : AppTheme.surfaceContainer
                        border.color: parent.selected ? AppTheme.dataTeal : AppTheme.outlineVariant
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 9; spacing: 2
                            Text { text: qsTr("场景 ") + String(index + 1).padStart(2, "0"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeMicro }
                            Text { Layout.fillWidth: true; text: modelData.title || "未命名场景"; color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true; elide: Text.ElideRight }
                            Text {
                                Layout.fillWidth: true
                                text: (modelData.castIds || []).length + " 人登场 · " + (modelData.beats || []).length
                                      + " 个节拍 · " + (root.sceneEventCounts[modelData.id] || 0) + " 件已确认事件"
                                color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro; elide: Text.ElideRight
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedSceneId = modelData.id }
                    }
                }
            }
            CompactButton {
                objectName: "sceneAdd"
                iconName: "add"; text: qsTr("添加场景");
                enabled: !!root.chapterId
                implicitHeight: 30
                Layout.leftMargin: 20
                onClicked: root.selectedSceneId = root.pageModel.addScene(root.chapterId)
            }
        }
        DK.ScrollView {
            id: editorScroll
            objectName: "sceneEditorScroll"
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.minimumWidth: 0
            clip: true; contentWidth: availableWidth
            ColumnLayout {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                spacing: AppTheme.spacingMd
                Rectangle {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    implicitHeight: sceneEditorContents.implicitHeight + 28
                    radius: AppTheme.controlRadius
                    color: AppTheme.surfaceContainer
                    border.color: AppTheme.outlineVariant
                    ColumnLayout {
                        id: sceneEditorContents
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 14
                        spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: qsTr("场景 ") + (root.scenes.findIndex(item => item.id === root.selectedSceneId) + 1); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeTitle4; font.bold: true }
                    CompactButton {
                        visible: !!root.scene
                        iconName: "chevronRight"; iconOnRight: true; text: qsTr("在此记录变化");
                        onClicked: root.recordChange(root.selectedSceneId, "")
                    }
                    CompactButton {
                        visible: !!root.scene
                        text: qsTr("移除");
                        onClicked: root.pageModel.removeScene(root.chapterId, root.selectedSceneId)
                    }
                }
                FieldSingleLine {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    label: "场景标题 / 地点 / 时间"
                    value: root.scene ? root.scene.title || "" : ""
                    dense: true; fieldHeight: 36
                    onEdited: text => root.pageModel.updateSceneField(root.chapterId, root.selectedSceneId, "title", text)
                }
                FieldMultiLine {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    label: "本场内容"
                    value: root.scene ? root.scene.summary || "" : ""
                    dense: true; fieldHeight: 72
                    onEdited: text => root.pageModel.updateSceneField(root.chapterId, root.selectedSceneId, "summary", text)
                }
                Text { visible: !!root.scene; text: qsTr("本场登场人物"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                Flow {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    Layout.preferredHeight: childrenRect.height
                    spacing: 10
                    Repeater {
                        model: root.characters
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: castCheck.implicitWidth + 15
                            height: 29; radius: height / 2
                            color: AppTheme.surfaceContainer; border.color: AppTheme.outlineVariant
                            DK.CheckBox {
                                id: castCheck
                                anchors.centerIn: parent
                                text: parent.modelData.title + (parent.modelData.type === "npc" ? " · 临时" : "")
                                checked: !!root.scene && (root.scene.castIds || []).includes(parent.modelData.id)
                                onToggled: root.pageModel.toggleSceneCast(root.chapterId, root.selectedSceneId, parent.modelData.id, checked)
                            }
                        }
                    }
                }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                ColumnLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: qsTr("场景节拍"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("节拍是故事位置；点击“记变化”只带入锚点。")
                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                    }
                }
                Text { visible: !!root.scene && (root.scene.beats || []).length === 0; text: qsTr("尚无节拍；事件也可放在场景末。"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                Repeater {
                    model: root.scene ? root.scene.beats || [] : []
                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Text { text: String(index + 1).padStart(2, "0"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                        QQC.TextField {
                            Layout.fillWidth: true
                            text: modelData.text || ""
                            onTextEdited: root.pageModel.updateBeat(root.chapterId, root.selectedSceneId, modelData.id, text)
                        }
                        CompactButton { text: qsTr("记变化"); onClicked: root.recordChange(root.selectedSceneId, modelData.id) }
                        CompactButton { iconName: "up"; Layout.preferredWidth: 28; enabled: index > 0; onClicked: root.pageModel.requestMoveBeat(root.chapterId, root.selectedSceneId, modelData.id, -1) }
                        CompactButton { iconName: "down"; Layout.preferredWidth: 28; enabled: index < (root.scene.beats || []).length - 1; onClicked: root.pageModel.requestMoveBeat(root.chapterId, root.selectedSceneId, modelData.id, 1) }
                        CompactButton { iconName: "cancel"; onClicked: root.pageModel.removeBeat(root.chapterId, root.selectedSceneId, modelData.id) }
                    }
                }
                CompactButton { visible: !!root.scene; iconName: "add"; text: qsTr("添加节拍"); onClicked: root.pageModel.addBeat(root.chapterId, root.selectedSceneId) }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                ColumnLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: qsTr("人物互动与关系焦点"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                    Text { Layout.fillWidth: true; text: qsTr("可引用多条并存关系；本场焦点不改变全局优先级。"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro; wrapMode: Text.Wrap }
                }
                Text {
                    visible: !!root.scene && (root.scene.interactions || []).length === 0
                    Layout.fillWidth: true
                    text: qsTr("本场尚未安排人物互动。")
                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                }
                Repeater {
                    model: root.scene ? root.scene.interactions || [] : []
                    delegate: Rectangle {
                        id: interactionRow
                        objectName: "sceneInteractionCard"
                        required property var modelData
                        required property int index
                        property int referenceView: OutlineScenePane.ReferencesCollapsed
                        Layout.fillWidth: true
                        implicitHeight: interactionContents.implicitHeight + 20
                        color: AppTheme.surfaceContainer
                        border.color: AppTheme.outlineVariant
                        ColumnLayout {
                            id: interactionContents
                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 7
                            RowLayout {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: qsTr("互动 ") + (interactionRow.index + 1); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true }
                                CompactButton { text: qsTr("移除"); onClicked: root.pageModel.removeInteraction(root.chapterId, root.selectedSceneId, interactionRow.modelData.id) }
                            }
                            QQC.TextField {
                                Layout.fillWidth: true
                                text: interactionRow.modelData.summary || ""
                                placeholderText: qsTr("这次互动如何推进情节或呈现关系？")
                                onTextEdited: root.pageModel.updateInteraction(root.chapterId, root.selectedSceneId, interactionRow.modelData.id, text)
                            }
                            RowLayout {
                                DK.Icon {
                                    name: interactionRow.referenceView === OutlineScenePane.ReferencesExpanded
                                          ? "chevronDown" : "chevronRight"
                                    color: AppTheme.dataTeal; size: AppTheme.iconSizeXs
                                }
                                Text {
                                    text: qsTr("引用已有关系 · %1 条").arg((interactionRow.modelData.relationIds || []).length)
                                    color: AppTheme.dataTeal; font.pixelSize: AppTheme.fontSizeCaption
                                }
                                TapHandler {
                                    onTapped: interactionRow.referenceView = interactionRow.referenceView === OutlineScenePane.ReferencesCollapsed
                                              ? OutlineScenePane.ReferencesExpanded : OutlineScenePane.ReferencesCollapsed
                                }
                            }
                            Flickable {
                                objectName: "sceneRelationRefs"
                                visible: interactionRow.referenceView === OutlineScenePane.ReferencesExpanded
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(relationChoices.implicitHeight, 150)
                                contentWidth: width
                                contentHeight: relationChoices.implicitHeight
                                clip: true
                                ColumnLayout {
                                    id: relationChoices
                                    width: parent.width
                                    spacing: 5
                                    Text { visible: root.relations.length === 0; text: qsTr("先到关系网络建立关系类型。"); color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                                    Repeater {
                                        model: root.relations
                                        delegate: DK.CheckBox {
                                            required property var modelData
                                            text: (modelData.fromName || "?") + " · " + (modelData.toName || "?") + " · " + (modelData.label || "关系")
                                            checked: (interactionRow.modelData.relationIds || []).includes(modelData.id)
                                            onToggled: root.pageModel.toggleInteractionRelation(root.chapterId, root.selectedSceneId,
                                                                                                  interactionRow.modelData.id, modelData.id, checked)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                CompactButton {
                    visible: !!root.scene
                    iconName: "add"; text: qsTr("添加互动");
                    onClicked: root.pageModel.addInteraction(root.chapterId, root.selectedSceneId)
                }
                Text {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    text: qsTr("引用关系仅表示本场重点呈现，不会建立、改变或结束关系。")
                    color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption; wrapMode: Text.Wrap
                }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
                Text { visible: !!root.scene; text: qsTr("本场写作安排"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                FieldMultiLine {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "情绪方向"
                    value: root.scene ? root.scene.emotion || "" : ""
                    fieldHeight: 65
                    onEdited: text => root.pageModel.updateSceneField(root.chapterId, root.selectedSceneId, "emotion", text)
                }
                FieldMultiLine {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "对话方向"
                    value: root.scene ? root.scene.dialogue || "" : ""
                    fieldHeight: 65
                    onEdited: text => root.pageModel.updateSceneField(root.chapterId, root.selectedSceneId, "dialogue", text)
                }
                FieldMultiLine {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "写作重点"
                    value: root.scene ? root.scene.focus || "" : ""
                    fieldHeight: 65
                    onEdited: text => root.pageModel.updateSceneField(root.chapterId, root.selectedSceneId, "focus", text)
                }
                RowLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    DK.ComboBox {
                        id: beatPicker
                        Layout.fillWidth: true
                        model: root.scene ? [{ id: "", label: "场景位置" }].concat((root.scene.beats || []).map(beat => ({ id: beat.id, label: beat.text }))) : []
                        textRole: "label"; valueRole: "id"
                    }
                    CompactButton {
                        objectName: "sceneRecordChange"
                        iconName: "chevronRight"; iconOnRight: true; text: qsTr("在此记录变化"); primary: true
                        onClicked: root.recordChange(root.selectedSceneId, beatPicker.currentValue || "")
                    }
                }
                    }
                }
                ColumnLayout {
                    visible: !root.scene
                    Layout.fillWidth: true
                    Text { text: qsTr("新建场景后开始编排"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBody }
                }
                ColumnLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: qsTr("本场已确认事实"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text { text: root.sceneEvents.length + " 件"; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption }
                    }
                    Text {
                        visible: root.sceneEvents.length === 0
                        text: qsTr("尚无确认事件；登场与互动本身不是变化。")
                        color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeCaption
                    }
                    Repeater {
                        model: root.sceneEvents
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 45; radius: AppTheme.radiusSm
                            color: AppTheme.successContainer; border.color: AppTheme.outlineVariant
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 6; spacing: 2
                                Text { text: qsTr("第 ") + (modelData.chapterNumber || "?") + " 章 · " + (modelData.title || "剧情事件"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true }
                                Text { text: (modelData.effects || []).length + " 项影响"; color: AppTheme.textTertiary; font.pixelSize: AppTheme.fontSizeMicro }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openChange(modelData.id) }
                        }
                    }
                }
            }
        }
        }
    }
}
