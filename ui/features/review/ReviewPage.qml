import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.pageMargin
        spacing: Appearance.pageSpacing
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Appearance.pageHeaderHeight
            ColumnLayout {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                spacing: Appearance.pageHeaderSpacing
                Text {
                    text: "WORKFLOW / 05"
                    color: Appearance.blue
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "审阅"
                    color: Appearance.text
                    font.pixelSize: 25
                    font.bold: true
                }
                Text {
                    text: "章节状态、重要版本与正文对比。"
                    color: Appearance.muted
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
            }
            QButton {
                text: "▷ 阅读当前章"
                onClicked: AppController.requestReader(AppController.selectedChapterId)
                Layout.alignment: Qt.AlignBottom
            }
            QButton {
                objectName: "compareLatestVersions"
                text: "⇄ 比较最近版本"
                primary: true
                enabled: AppController.selectedVersionCount >= 2
                opacity: enabled ? 1 : 0.5
                onClicked: AppController.compareLatestVersions()
                Layout.alignment: Qt.AlignBottom
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.sectionSpacing
            Repeater {
                model: [
                    {
                        title: "草稿",
                        count: AppController.draftCount,
                        color: Appearance.blue
                    },
                    {
                        title: "待审阅",
                        count: AppController.reviewCount,
                        color: Appearance.amber
                    },
                    {
                        title: "已定稿",
                        count: AppController.finalCount,
                        color: Appearance.mint
                    },
                    {
                        title: "版本记录",
                        count: AppController.versionCount,
                        color: Appearance.violet
                    }
                ]
                delegate: QPanel {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.panelPadding
                        spacing: 1
                        Text {
                            text: modelData.count
                            color: modelData.color
                            font.pixelSize: 21
                            font.bold: true
                        }
                        Text {
                            text: modelData.title
                            color: Appearance.muted
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Appearance.sectionSpacing
            QPanel {
                Layout.preferredWidth: Math.max(280, (root.width - 46) * 0.35)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.sectionSpacing
                    RowLayout {
                        Text {
                            text: "章节进度"
                            color: Appearance.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: AppController.chapterCount + " 章"
                            color: Appearance.dim
                            font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: reviewChapters
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: AppController.chapters()
                        clip: true
                        spacing: 5
                        delegate: Rectangle {
                            required property string itemId
                            required property string title
                            required property string subtitle
                            required property int number
                            required property string status
                            width: reviewChapters.width
                            height: 64
                            radius: Appearance.controlRadius
                            color: itemId === AppController.selectedChapterId ? Appearance.blueWash : reviewMouse.containsMouse ? Appearance.panelRaised : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 10
                                Text {
                                    text: String(number).padStart(2, "0")
                                    color: Appearance.blue
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        text: title
                                        color: Appearance.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: subtitle
                                        color: Appearance.dim
                                        font.pixelSize: 9
                                        Layout.fillWidth: true
                                    }
                                }
                                Text {
                                    text: status
                                    color: status === "已定稿" ? Appearance.mint : status === "待审阅" ? Appearance.amber : Appearance.dim
                                    font.pixelSize: 9
                                }
                            }
                            MouseArea {
                                id: reviewMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: AppController.selectedChapterId = itemId
                            }
                        }
                    }
                }
            }
            QPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.panelPadding
                    spacing: Appearance.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: "第 " + (AppController.currentChapterNumber || "—") + " 章 · " + AppController.chapterTitle
                                color: Appearance.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: "状态由作者手动设置；临近的自动记录会合并。"
                                color: Appearance.dim
                                font.pixelSize: 10
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        QComboBox {
                            id: reviewStatus
                            model: ["草稿", "待审阅", "已定稿"]
                            currentIndex: Math.max(0, model.indexOf(AppController.chapterStatus))
                            onActivated: AppController.setChapterStatus(currentText)
                            implicitWidth: 112
                            implicitHeight: 32
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Appearance.border
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        QButton {
                            objectName: "allVersionsFilter"
                            text: "全部版本"
                            compact: true
                            primary: !AppController.importantVersionsOnly
                            onClicked: AppController.importantVersionsOnly = false
                        }
                        QButton {
                            objectName: "importantVersionsFilter"
                            text: "重要版本"
                            compact: true
                            primary: AppController.importantVersionsOnly
                            onClicked: AppController.importantVersionsOnly = true
                        }
                        Item { Layout.fillWidth: true }
                        QButton {
                            text: "☆ 标记当前版本"
                            compact: true
                            enabled: !!AppController.selectedChapterId
                            onClicked: AppController.requestForm("version", "")
                        }
                    }
                    ListView {
                        id: versionList
                        Layout.fillWidth: true
                        Layout.preferredHeight: 190
                        Layout.minimumHeight: 100
                        model: AppController.visibleVersions()
                        clip: true
                        spacing: 4
                        delegate: QPanel {
                            required property int index
                            required property string itemId
                            required property string title
                            required property string subtitle
                            required property string kind
                            required property var record
                            width: versionList.width
                            height: 82
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 7
                                Rectangle {
                                    Layout.preferredWidth: 8
                                    Layout.preferredHeight: 8
                                    radius: Appearance.dotRadius
                                    color: kind === "milestone" ? Appearance.amber : Appearance.blue
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 50
                                    spacing: 4
                                    Text {
                                        text: (kind === "milestone" ? "☆ " : "") + title
                                        color: Appearance.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: subtitle + " · " + record.wordCount + " 字"
                                        color: Appearance.dim
                                        font.pixelSize: 9
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                GridLayout {
                                    columns: 2
                                    columnSpacing: 3
                                    rowSpacing: 3
                                    QButton {
                                        objectName: "nameVersion-" + itemId
                                        text: "命名"
                                        compact: true
                                        onClicked: AppController.requestForm("rename-version", itemId)
                                    }
                                    QButton {
                                        objectName: "restoreVersion-" + itemId
                                        text: "恢复"
                                        compact: true
                                        enabled: itemId !== AppController.versionAt(0).id
                                        opacity: enabled ? 1 : 0.45
                                        onClicked: AppController.requestConfirm("restore-version", itemId)
                                    }
                                    QButton {
                                        objectName: "selectLeftVersion-" + itemId
                                        text: "选左"
                                        compact: true
                                        primary: AppController.comparisonLeftId === itemId
                                        onClicked: AppController.selectVersionForComparison(itemId, true)
                                    }
                                    QButton {
                                        objectName: "selectRightVersion-" + itemId
                                        text: "选右"
                                        compact: true
                                        primary: AppController.comparisonRightId === itemId
                                        onClicked: AppController.selectVersionForComparison(itemId, false)
                                    }
                                }
                            }
                        }
                    }
                    Text {
                        visible: versionList.count === 0
                        text: AppController.importantVersionsOnly
                              ? "还没有重要版本，可标记当前版本或给记录命名。"
                              : "编辑正文后会出现版本记录。"
                        color: Appearance.muted
                        font.pixelSize: 11
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }
                    VersionCompare {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 120
                    }
                }
            }
        }
    }
}
