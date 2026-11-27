import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    objectName: "outlineScenePane"
    readonly property int revision: AppController.storyRevision
    property string chapterId: ""
    signal recordChange(string sceneId, string beatId)
    signal openChange(string eventId)
    property var scenes: revision >= 0 ? AppController.scenesForChapter(chapterId) : []
    property string selectedSceneId: ""
    readonly property var scene: scenes.find(item => item.id === selectedSceneId) || null
    readonly property var characters: revision >= 0 ? AppController.storyNodes().filter(node => node.type === "character") : []
    readonly property var relations: revision >= 0 ? AppController.relationTypes() : []
    readonly property var sceneEvents: revision >= 0 && scene
        ? AppController.storyEvents().filter(event => event.chapterId === chapterId && event.sceneId === selectedSceneId) : []
    onChapterIdChanged: selectedSceneId = scenes.length ? scenes[0].id : ""
    onScenesChanged: if (selectedSceneId && !scenes.some(item => item.id === selectedSceneId))
        selectedSceneId = scenes.length ? scenes[0].id : ""

    ColumnLayout {
        anchors.fill: parent
        spacing: Appearance.sectionSpacing
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text { text: "场景编排"; color: Appearance.text; font.pixelSize: 14; font.bold: true }
            Text {
                Layout.fillWidth: true
                text: "按故事顺序安排登场、互动和节拍；左侧是场景线，不是人物变化记录。"
                color: Appearance.muted; font.pixelSize: 10; wrapMode: Text.Wrap
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
        RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Appearance.sectionSpacing
        ColumnLayout {
            objectName: "sceneOrderPane"
            Layout.preferredWidth: Math.max(155, root.width * 0.27)
            Layout.fillWidth: false
            Layout.minimumWidth: 0
            Layout.fillHeight: true
            spacing: 7
            ListView {
                id: sceneList
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 3
                model: root.scenes
                delegate: Item {
                    required property var modelData
                    required property int index
                    width: sceneList.width
                    height: 79
                    readonly property bool selected: root.selectedSceneId === modelData.id
                    Rectangle {
                        x: 7; y: 19; width: 2; height: 70
                        color: "#527887"
                        visible: index < root.scenes.length - 1
                    }
                    Rectangle {
                        x: 2; y: 17; width: 12; height: 12; radius: 6
                        color: parent.selected ? "#8fd4c7" : "#25323a"
                        border.width: 2; border.color: "#8db5c0"
                    }
                    Rectangle {
                        x: 20; y: 0; width: parent.width - 20; height: 72
                        radius: 5
                        color: parent.selected ? "#30434a" : "#27323a"
                        border.color: parent.selected ? "#76a9ad" : "#3e4b55"
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 9; spacing: 2
                            Text { text: "场景 " + String(index + 1).padStart(2, "0"); color: "#91abb8"; font.pixelSize: 9 }
                            Text { Layout.fillWidth: true; text: modelData.title || "未命名场景"; color: Appearance.text; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight }
                            Text {
                                Layout.fillWidth: true
                                text: (modelData.castIds || []).length + " 人登场 · " + (modelData.beats || []).length
                                      + " 个节拍 · " + AppController.storyEvents().filter(event => event.sceneId === modelData.id).length + " 件已确认事件"
                                color: Appearance.dim; font.pixelSize: 9; elide: Text.ElideRight
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedSceneId = modelData.id }
                    }
                }
            }
            QButton {
                objectName: "sceneAdd"
                text: "＋ 添加场景"; compact: true
                enabled: !!root.chapterId
                Layout.leftMargin: 20
                onClicked: root.selectedSceneId = AppController.addScene(root.chapterId)
            }
        }
        QScrollView {
            id: editorScroll
            objectName: "sceneEditorScroll"
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.minimumWidth: 0
            clip: true; contentWidth: availableWidth
            ColumnLayout {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                spacing: 12
                Rectangle {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    implicitHeight: sceneEditorContents.implicitHeight + 28
                    radius: 6
                    color: "#222b33"
                    border.color: "#3d4b55"
                    ColumnLayout {
                        id: sceneEditorContents
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 14
                        spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "场景 " + (root.scenes.findIndex(item => item.id === root.selectedSceneId) + 1); color: Appearance.text; font.pixelSize: 13; font.bold: true }
                    QButton {
                        visible: !!root.scene
                        text: "在此记录变化 →"; compact: true
                        onClicked: root.recordChange(root.selectedSceneId, "")
                    }
                    QButton {
                        visible: !!root.scene
                        text: "移除"; compact: true
                        onClicked: AppController.removeScene(root.chapterId, root.selectedSceneId)
                    }
                }
                QField {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    label: "场景标题 / 地点 / 时间"
                    value: root.scene ? root.scene.title || "" : ""
                    dense: true; fieldHeight: 36
                    onEdited: AppController.updateSceneField(root.chapterId, root.selectedSceneId, "title", text)
                }
                QField {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    label: "本场内容"
                    value: root.scene ? root.scene.summary || "" : ""
                    multiline: true; dense: true; fieldHeight: 72
                    onEdited: AppController.updateSceneField(root.chapterId, root.selectedSceneId, "summary", text)
                }
                Text { visible: !!root.scene; text: "本场登场人物"; color: Appearance.muted; font.pixelSize: 11; font.bold: true }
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
                            height: 29; radius: 14
                            color: "#25343a"; border.color: "#40545b"
                            QCheckBox {
                                id: castCheck
                                anchors.centerIn: parent
                                text: parent.modelData.title
                                checked: !!root.scene && (root.scene.castIds || []).includes(parent.modelData.id)
                                onToggled: AppController.toggleSceneCast(root.chapterId, root.selectedSceneId, parent.modelData.id, checked)
                            }
                        }
                    }
                }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                RowLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "节拍"; color: Appearance.muted; font.pixelSize: 11; font.bold: true }
                    QButton { text: "＋ 节拍"; compact: true; onClicked: AppController.addBeat(root.chapterId, root.selectedSceneId) }
                }
                Text {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    text: "节拍是故事位置；点击“记变化”只带入锚点。"
                    color: Appearance.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                }
                Repeater {
                    model: root.scene ? root.scene.beats || [] : []
                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Text { text: String(index + 1).padStart(2, "0"); color: Appearance.dim; font.pixelSize: 10 }
                        QTextField {
                            Layout.fillWidth: true
                            text: modelData.text || ""
                            onTextEdited: AppController.updateBeat(root.chapterId, root.selectedSceneId, modelData.id, text)
                        }
                        QButton { text: "记变化"; compact: true; onClicked: root.recordChange(root.selectedSceneId, modelData.id) }
                        QButton { text: "×"; compact: true; onClicked: AppController.removeBeat(root.chapterId, root.selectedSceneId, modelData.id) }
                    }
                }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                RowLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "人物互动与关系焦点"; color: Appearance.muted; font.pixelSize: 11; font.bold: true }
                    QButton { text: "＋ 互动"; compact: true; onClicked: AppController.addInteraction(root.chapterId, root.selectedSceneId) }
                }
                Repeater {
                    model: root.scene ? root.scene.interactions || [] : []
                    delegate: ColumnLayout {
                        id: interactionRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Layout.fillWidth: true
                            QTextField {
                                Layout.fillWidth: true
                                text: modelData.summary || ""
                                placeholderText: "互动内容"
                                onTextEdited: AppController.updateInteraction(root.chapterId, root.selectedSceneId, modelData.id, text)
                            }
                            QButton { text: "×"; compact: true; onClicked: AppController.removeInteraction(root.chapterId, root.selectedSceneId, modelData.id) }
                        }
                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredHeight: childrenRect.height
                            spacing: 9
                            Repeater {
                                model: root.relations
                                delegate: QCheckBox {
                                    required property var modelData
                                    text: modelData.label
                                    checked: (interactionRow.modelData.relationIds || []).includes(modelData.id)
                                    onToggled: AppController.toggleInteractionRelation(root.chapterId, root.selectedSceneId,
                                                                                          interactionRow.modelData.id, modelData.id, checked)
                                }
                            }
                        }
                    }
                }
                Text {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    text: "引用关系仅表示本场重点呈现，不会建立、改变或结束关系。"
                    color: Appearance.dim; font.pixelSize: 10; wrapMode: Text.Wrap
                }
                Rectangle { visible: !!root.scene; Layout.fillWidth: true; Layout.preferredHeight: 1; color: Appearance.border }
                Text { visible: !!root.scene; text: "本场写作安排"; color: Appearance.text; font.pixelSize: 11; font.bold: true }
                QField {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "情绪方向"
                    value: root.scene ? root.scene.emotion || "" : ""
                    multiline: true; fieldHeight: 65
                    onEdited: AppController.updateSceneField(root.chapterId, root.selectedSceneId, "emotion", text)
                }
                QField {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "对话方向"
                    value: root.scene ? root.scene.dialogue || "" : ""
                    multiline: true; fieldHeight: 65
                    onEdited: AppController.updateSceneField(root.chapterId, root.selectedSceneId, "dialogue", text)
                }
                QField {
                    visible: !!root.scene
                    Layout.fillWidth: true; label: "写作重点"
                    value: root.scene ? root.scene.focus || "" : ""
                    multiline: true; fieldHeight: 65
                    onEdited: AppController.updateSceneField(root.chapterId, root.selectedSceneId, "focus", text)
                }
                RowLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    QComboBox {
                        id: beatPicker
                        Layout.fillWidth: true
                        model: root.scene ? [{ id: "", label: "场景位置" }].concat((root.scene.beats || []).map(beat => ({ id: beat.id, label: beat.text }))) : []
                        textRole: "label"; valueRole: "id"
                    }
                    QButton {
                        objectName: "sceneRecordChange"
                        text: "在此记录变化 →"; compact: true; primary: true
                        onClicked: root.recordChange(root.selectedSceneId, beatPicker.currentValue || "")
                    }
                }
                    }
                }
                ColumnLayout {
                    visible: !root.scene
                    Layout.fillWidth: true
                    Text { text: "新建场景后开始编排"; color: Appearance.muted; font.pixelSize: 12 }
                }
                ColumnLayout {
                    visible: !!root.scene
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "本场已确认事实"; color: Appearance.text; font.pixelSize: 11; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text { text: root.sceneEvents.length + " 件"; color: Appearance.dim; font.pixelSize: 10 }
                    }
                    Text {
                        visible: root.sceneEvents.length === 0
                        text: "尚无确认事件；登场与互动本身不是变化。"
                        color: Appearance.dim; font.pixelSize: 10
                    }
                    Repeater {
                        model: root.sceneEvents
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 45; radius: 4
                            color: "#25332f"; border.color: "#405a4e"
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 6; spacing: 2
                                Text { text: "第 " + (modelData.chapterNumber || "?") + " 章 · " + (modelData.title || "剧情事件"); color: Appearance.text; font.pixelSize: 10; font.bold: true }
                                Text { text: (modelData.effects || []).length + " 项影响"; color: Appearance.dim; font.pixelSize: 9 }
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
