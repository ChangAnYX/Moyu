import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "版本差异"
                color: Appearance.muted
                font.pixelSize: 11
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: AppController.comparisonMessage
                color: Appearance.dim
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.maximumWidth: 280
            }
            QButton {
                objectName: "runVersionCompare"
                text: "查看差异"
                compact: true
                enabled: !AppController.comparisonBusy
                opacity: enabled ? 1 : 0.5
                onClicked: AppController.compareSelectedVersions()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            QComboBox {
                id: leftVersion
                objectName: "leftVersionPicker"
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                model: AppController.versions()
                textRole: "title"
                valueRole: "itemId"
                currentIndex: AppController.versionIndexById(AppController.comparisonLeftId)
                displayText: currentIndex < 0 ? "选择左侧版本" : currentText
                onActivated: (index) => AppController.selectVersionForComparison(
                                 AppController.versionAt(index).id, true)
            }
            Text {
                text: "对比"
                color: Appearance.dim
                font.pixelSize: 10
            }
            QComboBox {
                id: rightVersion
                objectName: "rightVersionPicker"
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                model: AppController.versions()
                textRole: "title"
                valueRole: "itemId"
                currentIndex: AppController.versionIndexById(AppController.comparisonRightId)
                displayText: currentIndex < 0 ? "选择右侧版本" : currentText
                onActivated: (index) => AppController.selectVersionForComparison(
                                 AppController.versionAt(index).id, false)
            }
        }

        RowLayout {
            visible: AppController.comparisonReady
            Layout.fillWidth: true
            Text {
                text: AppController.versionById(AppController.comparisonLeftId).title || "左侧"
                color: Appearance.muted
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: AppController.versionById(AppController.comparisonRightId).title || "右侧"
                color: Appearance.muted
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        ListView {
            id: diffList
            objectName: "versionDiffList"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 3
            model: AppController.versionDiffRows()
            visible: AppController.comparisonReady
            delegate: Item {
                required property var record
                width: diffList.width
                height: Math.max(38, leftText.implicitHeight + 18,
                                 rightText.implicitHeight + 18)
                Row {
                    anchors.fill: parent
                    spacing: 8
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: parent.height
                        radius: 6
                        color: record.leftKind === "removed" ? Appearance.dangerSurface : Appearance.inputBackground
                        Text {
                            id: leftText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 9
                            text: record.left || " "
                            color: record.leftKind === "removed" ? Appearance.dangerText : Appearance.muted
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                    }
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: parent.height
                        radius: 6
                        color: record.rightKind === "added" ? Appearance.successSurface : Appearance.inputBackground
                        Text {
                            id: rightText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 9
                            text: record.right || " "
                            color: record.rightKind === "added" ? Appearance.mint : Appearance.muted
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: !AppController.comparisonReady
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Appearance.inputBackground
            radius: 8
            border.color: Appearance.border
            Text {
                anchors.centerIn: parent
                width: parent.width - 20
                text: AppController.comparisonMessage
                color: Appearance.dim
                font.pixelSize: 11
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
