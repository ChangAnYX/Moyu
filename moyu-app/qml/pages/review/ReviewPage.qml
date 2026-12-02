import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: qsTr("WORKFLOW / 05")
                title: qsTr("审阅")
                description: qsTr("章节状态、重要版本与正文对比。")
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Button {
                iconName: "readingMode"
                text: qsTr("阅读当前章")
                onClicked: AppController.requestReader(AppController.selectedChapterId)
                Layout.alignment: Qt.AlignBottom
            }
            DK.Button {
                objectName: "compareLatestVersions"
                text: qsTr("⇄ 比较最近版本")
                primary: true
                enabled: AppController.selectedVersionCount >= 2
                opacity: enabled ? 1 : 0.5
                onClicked: AppController.compareLatestVersions()
                Layout.alignment: Qt.AlignBottom
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: AppTheme.sectionSpacing
            Repeater {
                model: [
                    {
                        title: "草稿",
                        count: AppController.draftCount,
                        color: DK.Theme.blue
                    },
                    {
                        title: "待审阅",
                        count: AppController.reviewCount,
                        color: AppTheme.amber
                    },
                    {
                        title: "已定稿",
                        count: AppController.finalCount,
                        color: AppTheme.mint
                    },
                    {
                        title: "版本记录",
                        count: AppController.versionCount,
                        color: AppTheme.violet
                    }
                ]
                delegate: Panel {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: AppTheme.panelPadding
                        spacing: 1
                        Text {
                            text: modelData.count
                            color: modelData.color
                            font.pixelSize: 21
                            font.bold: true
                        }
                        Text {
                            text: modelData.title
                            color: DK.Theme.muted
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.sectionSpacing
            Panel {
                Layout.preferredWidth: Math.max(280, (root.width - 46) * 0.35)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.sectionSpacing
                    RowLayout {
                        Text {
                            text: qsTr("章节进度")
                            color: DK.Theme.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: AppController.chapterCount + " 章"
                            color: DK.Theme.dim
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
                            radius: AppTheme.cornerRadius
                            color: itemId === AppController.selectedChapterId ? DK.Theme.blueWash : reviewMouse.containsMouse ? DK.Theme.panelRaised : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 10
                                Text {
                                    text: String(number).padStart(2, "0")
                                    color: DK.Theme.blue
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        text: title
                                        color: DK.Theme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: subtitle
                                        color: DK.Theme.dim
                                        font.pixelSize: 9
                                        Layout.fillWidth: true
                                    }
                                }
                                Text {
                                    text: status
                                    color: status === "已定稿" ? AppTheme.mint : status === "待审阅" ? AppTheme.amber : DK.Theme.dim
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
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: qsTr("第 ") + (AppController.currentChapterNumber || "—") + " 章 · " + AppController.chapterTitle
                                color: DK.Theme.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: qsTr("状态由作者手动设置；临近的自动记录会合并。")
                                color: DK.Theme.dim
                                font.pixelSize: 10
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        DK.ComboBox {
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
                        color: DK.Theme.border
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        DK.Button {
                            objectName: "allVersionsFilter"
                            text: qsTr("全部版本")
                            compact: true
                            primary: !AppController.importantVersionsOnly
                            onClicked: AppController.importantVersionsOnly = false
                        }
                        DK.Button {
                            objectName: "importantVersionsFilter"
                            text: qsTr("重要版本")
                            compact: true
                            primary: AppController.importantVersionsOnly
                            onClicked: AppController.importantVersionsOnly = true
                        }
                        Item { Layout.fillWidth: true }
                        DK.Button {
                            text: qsTr("☆ 标记当前版本")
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
                        delegate: Panel {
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
                                    radius: Math.min(AppTheme.cornerRadius, height / 2)
                                    color: kind === "milestone" ? AppTheme.amber : DK.Theme.blue
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 50
                                    spacing: 4
                                    Text {
                                        text: (kind === "milestone" ? "☆ " : "") + title
                                        color: DK.Theme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: subtitle + " · " + record.wordCount + " 字"
                                        color: DK.Theme.dim
                                        font.pixelSize: 9
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                GridLayout {
                                    columns: 2
                                    columnSpacing: 3
                                    rowSpacing: 3
                                    DK.Button {
                                        objectName: "nameVersion-" + itemId
                                        text: qsTr("命名")
                                        compact: true
                                        onClicked: AppController.requestForm("rename-version", itemId)
                                    }
                                    DK.Button {
                                        objectName: "restoreVersion-" + itemId
                                        text: qsTr("恢复")
                                        compact: true
                                        enabled: itemId !== AppController.versionAt(0).id
                                        opacity: enabled ? 1 : 0.45
                                        onClicked: AppController.requestConfirm("restore-version", itemId)
                                    }
                                    DK.Button {
                                        objectName: "selectLeftVersion-" + itemId
                                        text: qsTr("选左")
                                        compact: true
                                        primary: AppController.comparisonLeftId === itemId
                                        onClicked: AppController.selectVersionForComparison(itemId, true)
                                    }
                                    DK.Button {
                                        objectName: "selectRightVersion-" + itemId
                                        text: qsTr("选右")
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
                        color: DK.Theme.muted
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

