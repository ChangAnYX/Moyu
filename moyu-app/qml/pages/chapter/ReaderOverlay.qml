import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimModeless
    id: root
    property var chapter: AppController.chapterById(AppController.readerChapterId)
    property int readingFontSize: 18

    parent: QQC.Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape
    background: Rectangle { color: AppTheme.background }

    function openFor(): void {
        readingFontSize = 18;
        open();
        readingScroll.contentItem.contentY = 0;
    }
    Connections {
        target: AppController
        function onReaderChapterChanged(): void { readingScroll.contentItem.contentY = 0 }
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 10
            Text {
                text: AppController.projectTitle + " · 沉浸阅读"
                color: AppTheme.text
                font.pixelSize: 14
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton { text: qsTr("A−"); onClicked: root.readingFontSize = Math.max(14, root.readingFontSize - 1) }
            CompactButton { text: qsTr("A+"); onClicked: root.readingFontSize = Math.min(28, root.readingFontSize + 1) }
            CompactButton { text: qsTr("退出阅读"); onClicked: root.close() }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
        DK.ScrollView {
            id: readingScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            ColumnLayout {
                width: Math.min(850, Math.max(0, readingScroll.availableWidth - 80))
                x: Math.max(30, (readingScroll.availableWidth - width) / 2)
                spacing: 26
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 54
                    text: qsTr("第 ") + (root.chapter.number || "—") + " 章 · " + (root.chapter.title || "未命名")
                    color: AppTheme.text
                    font.pixelSize: 28
                    font.bold: true
                    wrapMode: Text.Wrap
                }
                Text {
                    Layout.fillWidth: true
                    text: root.chapter.body || "（待写）"
                    textFormat: Text.PlainText
                    color: AppTheme.text
                    font.pixelSize: root.readingFontSize
                    lineHeight: 1.7
                    wrapMode: Text.Wrap
                }
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            CompactButton { iconName: "chevronLeft"; text: qsTr("上一章"); onClicked: AppController.stepReader(-1) }
            Item { Layout.fillWidth: true }
            Text { text: String(root.readingFontSize) + " px"; color: AppTheme.dim; font.pixelSize: 11 }
            Item { Layout.fillWidth: true }
            CompactButton { iconName: "chevronRight"; iconOnRight: true; text: qsTr("下一章"); onClicked: AppController.stepReader(1) }
        }
    }
}

