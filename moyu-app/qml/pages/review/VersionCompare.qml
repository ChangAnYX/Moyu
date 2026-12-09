import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    required property var reviewState

    ColumnLayout {
        anchors.fill: parent
        spacing: AppTheme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: qsTr("版本差异")
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeBodySmall
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.reviewState.comparisonMessage
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
                elide: Text.ElideRight
                Layout.maximumWidth: 280
            }
            CompactButton {
                objectName: "runVersionCompare"
                text: qsTr("查看差异")
                enabled: !root.reviewState.comparisonBusy
                opacity: enabled ? 1 : 0.5
                onClicked: root.reviewState.compareSelectedVersions()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: AppTheme.spacingSm
            DK.ComboBox {
                id: leftVersion
                objectName: "leftVersionPicker"
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                model: root.reviewState.versions()
                textRole: "title"
                valueRole: "itemId"
                currentIndex: root.reviewState.versionIndexById(root.reviewState.comparisonLeftId)
                displayText: currentIndex < 0 ? "选择左侧版本" : currentText
                onActivated: (index) => root.reviewState.selectVersionForComparison(
                                 root.reviewState.versionAt(index).id, true)
            }
            Text {
                text: qsTr("对比")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
            }
            DK.ComboBox {
                id: rightVersion
                objectName: "rightVersionPicker"
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                model: root.reviewState.versions()
                textRole: "title"
                valueRole: "itemId"
                currentIndex: root.reviewState.versionIndexById(root.reviewState.comparisonRightId)
                displayText: currentIndex < 0 ? "选择右侧版本" : currentText
                onActivated: (index) => root.reviewState.selectVersionForComparison(
                                 root.reviewState.versionAt(index).id, false)
            }
        }

        RowLayout {
            visible: root.reviewState.comparisonReady
            Layout.fillWidth: true
            Text {
                text: root.reviewState.versionById(root.reviewState.comparisonLeftId).title || "左侧"
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeCaption
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: root.reviewState.versionById(root.reviewState.comparisonRightId).title || "右侧"
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeCaption
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        DiffView {
            objectName: "versionDiffList"
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.reviewState.versionDiffRows()
            visible: root.reviewState.comparisonReady
        }

        Rectangle {
            visible: !root.reviewState.comparisonReady
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: AppTheme.surfaceContainer
            radius: AppTheme.panelRadius
            border.color: AppTheme.outlineVariant
            Text {
                anchors.centerIn: parent
                width: parent.width - 20
                text: root.reviewState.comparisonMessage
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeBodySmall
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}

