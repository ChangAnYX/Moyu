import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    signal closeRequested()
    signal characterRequested(string characterId)
    focus: visible
    Keys.onEscapePressed: event => {
        root.closeRequested();
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: AppTheme.scrimSoft
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: drawer
        width: Math.min(490, root.width - 18)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 9
        color: DK.Theme.sidebar
        radius: 16
        border.color: DK.Theme.borderStrong

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 17
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 3
                    Text {
                        text: qsTr("CHARACTER LINKS")
                        color: DK.Theme.blue
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.4
                    }
                    Text {
                        text: qsTr("关系网络")
                        color: DK.Theme.text
                        font.pixelSize: 19
                        font.bold: true
                    }
                    Text {
                        text: qsTr("围绕当前人物编辑双向关系与剧情影响。")
                        color: DK.Theme.dim
                        font.pixelSize: 10
                    }
                }
                Item { Layout.fillWidth: true }
                DK.Button {
                    objectName: "relationDrawerClose"
                    iconName: "cancel"
                    compact: true
                    onClicked: root.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 125
                color: DK.Theme.sidebar
                radius: 12
                border.color: DK.Theme.borderStrong

                Text {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    text: AppController.selectedRelationCount + " 条关系 · "
                          + AppController.characterCount + " 张人物卡"
                    color: DK.Theme.dim
                    font.pixelSize: 9
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 22
                    width: 150
                    height: 57
                    radius: 12
                    color: AppTheme.selection
                    border.color: DK.Theme.selectionBorder
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 16
                            color: AppController.characterById(AppController.selectedCharacterId).color || AppTheme.violet
                            Text {
                                anchors.centerIn: parent
                                text: AppController.characterName.substring(0, 1)
                                color: "white"
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: AppController.characterName
                                color: DK.Theme.text
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                text: qsTr("当前人物")
                                color: DK.Theme.muted
                                font.pixelSize: 9
                            }
                        }
                    }
                }
                Flickable {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    anchors.bottomMargin: 8
                    height: 30
                    clip: true
                    contentWidth: relationNodes.implicitWidth
                    contentHeight: height
                    Row {
                        id: relationNodes
                        spacing: 6
                        Repeater {
                            model: AppController.selectedRelations()
                            delegate: Rectangle {
                                required property string title
                                required property string meta
                                required property var record
                                height: 28
                                width: nodeText.implicitWidth + 20
                                radius: 8
                                color: DK.Theme.panelRaised
                                border.color: DK.Theme.borderStrong
                                Text {
                                    id: nodeText
                                    anchors.centerIn: parent
                                    text: title + " · " + meta
                                    color: DK.Theme.text
                                    font.pixelSize: 9
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.characterRequested(record.targetId)
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: qsTr("关系明细")
                    color: DK.Theme.text
                    font.pixelSize: 12
                    font.bold: true
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: qsTr("关系、描述均可直接编辑")
                    color: DK.Theme.dim
                    font.pixelSize: 10
                }
            }

            ListView {
                id: relationList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 72
                clip: true
                spacing: 8
                model: AppController.selectedRelations()
                delegate: Rectangle {
                    required property string itemId
                    required property string title
                    required property string subtitle
                    required property string body
                    required property string meta
                    required property string accentColor
                    required property var record
                    width: relationList.width - 3
                    height: 142
                    radius: 11
                    color: DK.Theme.panelRaised
                    border.color: DK.Theme.borderStrong
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: 15
                                color: accentColor
                                Text {
                                    anchors.centerIn: parent
                                    text: title.substring(0, 1)
                                    color: "white"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                            ColumnLayout {
                                spacing: 1
                                Text { text: title; color: DK.Theme.text; font.pixelSize: 11; font.bold: true }
                                Text { text: subtitle; color: DK.Theme.dim; font.pixelSize: 9 }
                            }
                            Item { Layout.fillWidth: true }
                            DK.Button {
                                text: qsTr("移除")
                                compact: true
                                onClicked: AppController.removeRelation(itemId)
                            }
                        }
                        QQC.TextField {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 29
                            text: meta
                            color: DK.Theme.text
                            font.pixelSize: 10
                            onTextEdited: AppController.updateRelationField(itemId, "label", text)
                            background: Rectangle { color: DK.Theme.inputBackground; radius: 7; border.color: DK.Theme.borderStrong }
                        }
                        DK.TextArea {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: body
                            color: DK.Theme.text
                            font.pixelSize: 10
                            wrapMode: TextEdit.Wrap
                            onTextChanged: if (activeFocus) AppController.updateRelationField(itemId, "note", text)
                            background: Rectangle { color: DK.Theme.inputBackground; radius: 7; border.color: DK.Theme.borderStrong }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: relationList.count === 0
                    text: qsTr("当前人物尚无关系，使用下方表单添加第一条。")
                    color: DK.Theme.dim
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    width: parent.width - 30
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
            Text { text: qsTr("建立关系"); color: DK.Theme.text; font.pixelSize: 12; font.bold: true }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                DK.ComboBox {
                    id: targetPicker
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    model: AppController.relationTargets
                    textRole: "title"
                    valueRole: "id"
                }
                QQC.TextField {
                    id: relationLabel
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    placeholderText: qsTr("关系类型")
                    color: DK.Theme.text
                    font.pixelSize: 10
                    background: Rectangle { color: DK.Theme.inputBackground; radius: 8; border.color: DK.Theme.borderStrong }
                }
            }
            DK.TextArea {
                id: relationNote
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                placeholderText: qsTr("关系如何形成、变化，以及对情节的影响")
                color: DK.Theme.text
                font.pixelSize: 10
                wrapMode: TextEdit.Wrap
                background: Rectangle { color: DK.Theme.inputBackground; radius: 8; border.color: DK.Theme.borderStrong }
            }
            DK.Button {
                iconName: "add"
                text: qsTr("添加到关系网络")
                primary: true
                Layout.fillWidth: true
                enabled: targetPicker.currentIndex >= 0
                onClicked: {
                    AppController.addRelation(targetPicker.currentValue, relationLabel.text, relationNote.text);
                    relationLabel.clear();
                    relationNote.clear();
                }
            }
        }
    }
}

