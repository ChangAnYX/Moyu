import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: qsTr("版本差异")
                color: DK.Theme.muted
                font.pixelSize: 11
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: AppController.comparisonMessage
                color: DK.Theme.dim
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.maximumWidth: 280
            }
            DK.Button {
                objectName: "runVersionCompare"
                text: qsTr("查看差异")
                compact: true
                enabled: !AppController.comparisonBusy
                opacity: enabled ? 1 : 0.5
                onClicked: AppController.compareSelectedVersions()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            DK.ComboBox {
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
                text: qsTr("对比")
                color: DK.Theme.dim
                font.pixelSize: 10
            }
            DK.ComboBox {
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
                color: DK.Theme.muted
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: AppController.versionById(AppController.comparisonRightId).title || "右侧"
                color: DK.Theme.muted
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        DiffView {
            objectName: "versionDiffList"
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: AppController.versionDiffRows()
            visible: AppController.comparisonReady
        }

        Rectangle {
            visible: !AppController.comparisonReady
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: DK.Theme.inputBackground
            radius: 8
            border.color: DK.Theme.border
            Text {
                anchors.centerIn: parent
                width: parent.width - 20
                text: AppController.comparisonMessage
                color: DK.Theme.dim
                font.pixelSize: 11
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}

