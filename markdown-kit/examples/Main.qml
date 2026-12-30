import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MarkdownKit as MK

ApplicationWindow {
    id: window
    visible: true
    width: 980
    height: 760
    minimumWidth: 680
    minimumHeight: 520
    title: qsTr("MarkdownKit · 江湖夜雨")
    color: "#FCFDFB"

    property string sourceText: "# 第七章 江湖夜雨\n\n%% 客栈\n\n夜雨敲着青瓦，客栈里只剩一盏灯。\n\n沈秋白推开了 **木门**，看见店家把热茶放在桌边。\n\n%> 进入客栈\n\n所有人突然停止交谈。\n\n%% 后院\n\n更深时，檐下的水声忽然停了。\n\n墙头掠过一道影子，落进积水里。\n\n%% 竹林\n\n天将亮未亮，山路被薄雾封住。"
    Timer {
        id: generator
        interval: 65
        repeat: true
        property string token
        property string remaining
        property var target
        function generate(mode) {
            const source = editor.document.markdown
            let start = editor.selectionStart
            let end = editor.selectionEnd
            if (mode === "read") {
                target = reader.stream
                remaining = "# 江湖夜雨\n\n窗外的 **雨声** 轻了。\n\n| 地点 | 时辰 |\n| --- | --- |\n| 客栈 | 子时 |\n\n%% 竹林\n\n天将亮未亮。"
                token = target.begin()
                reading.open()
            } else {
                target = editor.revision
                if (mode === "scene") {
                    start = end = source.length
                    remaining = "\n\n%% 渡口\n\n渡船已经离岸，岸边却还有一盏灯。"
                } else if (mode === "insert") {
                    end = start
                    remaining = "檐下，一滴水落在他的袖口。"
                } else {
                    const original = "所有人突然停止交谈。"
                    if (start === end) {
                        start = source.indexOf(original)
                        if (start < 0) start = editor.selectionStart
                        end = source.startsWith(original,start) ? start + original.length : editor.document.paragraphEnd(start)
                    }
                    remaining = "众人忽然停止交谈，客栈里只剩下雨声。"
                }
                token = target.beginCandidate(start,end,mode)
                editor.scrollToPosition(start)
            }
            if (token) restart()
        }
        onTriggered: {
            if (!remaining.length || !target.running) {
                stop()
                if (target.running) target.finish(token)
            } else {
                if (!target.append(token,remaining.slice(0,2))) stop()
                remaining = remaining.slice(2)
            }
        }
    }
    MK.RevisionHistory {
        id: historyDialog
        revision: editor.revision
        anchors.centerIn: parent
        width: Math.min(600,window.width-50)
        height: window.height*0.7
    }
    Dialog {
        id: reading
        anchors.centerIn: parent
        width: Math.min(650,window.width-50)
        height: window.height*0.75
        modal: true
        title: reader.stream.running ? qsTr("正在生成…") : qsTr("阅读预览")
        standardButtons: reader.stream.running ? Dialog.Cancel : Dialog.Close
        onClosed: if (reader.stream.running) reader.stream.cancel(generator.token)
        contentItem: MK.StreamingMarkdownView { id: reader; rules: editor.document.rules }
    }

    MK.MarkdownEditor {
        id: editor
        onImagePasteRequested: image => insertImage(playgroundImages.store(image))
        objectName: "demoEditor"
        anchors.top: navigation.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: actionBar.top
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        anchors.topMargin: 14
        anchors.bottomMargin: 10
        sectionStyle: "heading"
        showMarkdownMarkers: false
        annotationMode: placement.currentIndex === 0 ? "popup" : "summary"
        author: qsTr("沈砚")
        placeholderText: qsTr("从这里开始写正文…")
        textColor: "#243632"
        selectionColor: "#CBE7DE"
        fontPixelSize: 18
        document.rules: [
            { name: "scene", marker: "%%", level: 1 },
            { name: "beat", marker: "%>", level: 2 },
            { name: "highlight", kind: "inline", marker: "==", closing: "==" }
        ]
        Component.onCompleted: {
            document.resetContent("playground", window.sourceText)
            const p = window.sourceText.indexOf("木门")
            const id = annotations.add(p, p + 2, qsTr("这里可以增加人物犹豫的动作。"), qsTr("林笙"))
            annotations.reply(id, qsTr("保留雨声，它和场景节奏相照应。"), qsTr("沈砚"))
        }
    }

    RowLayout {
        id: navigation
        anchors.top: modeBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        height: 42
        Label { text: qsTr("场景"); color: "#225C50"; font.bold: true }
        ListView {
            id: scenes
            objectName: "sceneNavigation"
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: ListView.Horizontal
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            spacing: 6
            model: editor.document.nodes.filter(node => node.type === "scene")
            ScrollBar.horizontal: ScrollBar {}
            delegate: ToolButton {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(200, implicitWidth)
                text: qsTr("%1  %2").arg(modelData.ordinal).arg(modelData.title)
                onClicked: editor.scrollToNode(modelData.id)
                onPressAndHold: editor.selectNode(modelData.id)
            }
        }
    }

    Rectangle {
        id: modeBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 54
        color: "#FCFDFB"
        border.color: "#D9E3DE"
        z: 20
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            spacing: 8
            Label { text: qsTr("MarkdownKit"); color: "#225C50"; font.bold: true }
            Item { Layout.fillWidth: true }
            ToolButton {
                text: qsTr("流式生成 ▾")
                enabled: !generator.running && !editor.revision.changes.length
                focusPolicy: Qt.NoFocus
                onClicked: streamMenu.open()
                Menu {
                    id: streamMenu
                    y: parent.height
                    MenuItem { text: qsTr("阅读预览"); onTriggered: generator.generate("read") }
                    MenuItem { text: qsTr("光标处插入"); onTriggered: generator.generate("insert") }
                    MenuItem { text: qsTr("修订建议"); onTriggered: generator.generate("revision") }
                    MenuItem { text: qsTr("场景规划"); onTriggered: generator.generate("scene") }
                }
            }
            ToolButton { text: qsTr("修订历史"); onClicked: historyDialog.open() }
            Label { text: qsTr("批注"); color: "#225C50" }
            TabBar {
                id: placement
                Layout.preferredWidth: 200
                currentIndex: 1
                TabButton { text: qsTr("浮窗") }
                TabButton { text: qsTr("段下嵌入") }
            }
        }
    }

    Rectangle {
        id: actionBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 58
        z: 20
        color: "#F1F6F3"
        border.color: "#D9E3DE"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 8
            ToolButton {
                id: editMenuButton
                text: qsTr("编辑 ▴")
                focusPolicy: Qt.NoFocus
                onClicked: editMenu.popup(0,-editMenu.implicitHeight)
                Menu {
                    id: editMenu
                    MenuItem { text: qsTr("查找与替换"); onTriggered: Qt.callLater(editor.openSearch, true) }
                    MenuSeparator {}
                    MenuItem { text: qsTr("在下方插入行"); onTriggered: editor.command("insertRow") }
                    MenuItem { text: qsTr("删除当前行"); onTriggered: editor.command("deleteRow") }
                    MenuItem { text: qsTr("在右侧插入列"); onTriggered: editor.command("insertColumn") }
                    MenuItem { text: qsTr("删除当前列"); onTriggered: editor.command("deleteColumn") }
                    MenuSeparator {}
                    Menu {
                        title: qsTr("图片宽度")
                        MenuItem { text: "160 px"; onTriggered: editor.resizeImage(160) }
                        MenuItem { text: "320 px"; onTriggered: editor.resizeImage(320) }
                        MenuItem { text: "480 px"; onTriggered: editor.resizeImage(480) }
                    }
                }
            }
            ToolButton { text: qsTr("加粗"); enabled: true; onClicked: editor.toggleBold() }
            ToolButton { text: qsTr("斜体"); enabled: true; onClicked: editor.toggleItalic() }
            ToolButton { text: qsTr("引用"); enabled: true; onClicked: editor.toggleBlockQuote() }
            ToolButton { text: qsTr("列表"); enabled: true; onClicked: editor.toggleBulletList() }
            ToolButton { text: qsTr("添加批注"); focusPolicy: Qt.NoFocus; onClicked: editor.requestAnnotation() }
            ToolButton {
                text: qsTr("生成修订")
                objectName: "generateRevision"
                focusPolicy: Qt.NoFocus
                enabled: !generator.running && !editor.revision.changes.length
                onClicked: generator.generate("revision")
            }
            ToolButton { text: qsTr("撤销"); enabled: editor.canUndo; onClicked: editor.undo() }
            ToolButton { text: qsTr("重做"); enabled: editor.canRedo; onClicked: editor.redo() }
            Item { Layout.fillWidth: true }
            Label { text: qsTr("%1 字 · %2 个场景").arg(editor.document.markdown.length).arg(scenes.count); color: "#71817A" }
        }
    }

    // 通过键盘 Ctrl+B、Ctrl+I、Ctrl+Z、Ctrl+Y 直接编辑上方正文。
    Shortcut { sequence: "Ctrl+B"; enabled: true; onActivated: editor.toggleBold() }
    Shortcut { sequence: "Ctrl+I"; enabled: true; onActivated: editor.toggleItalic() }
}
