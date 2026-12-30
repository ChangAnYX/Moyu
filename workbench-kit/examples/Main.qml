pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import WorkbenchKit
import DesignKit as DK

QQC.ApplicationWindow {
    id: window
    objectName: "workbenchDemoWindow"
    width: 1360; height: 880
    minimumWidth: 800; minimumHeight: 540
    visible: true
    title: "WorkbenchKit · Dock 工作台"
    color: DK.Theme.neutralDisabled
    WorkbenchController {
        id: dock
        objectName: "workbenchController"
        storagePath: layoutFilePath
        onActionTriggered: (viewId, actionId) => {
            const item = dock.contentItem(viewId)
            if (item && actionId === "refresh") item.counter++
            status.text = viewId + " · " + actionId
        }
        onErrorChanged: if (lastError) status.text = lastError
        onOperationCommitted: operation => status.text = qsTr("操作完成：") + operation
        onContentError: (id, message) => status.text = id + ": " + message
    }
    Component { id: filesContent; DemoTool { toolViewId: "files"; caption: "文件 · 工作目录" } }
    Component { id: timelineContent; DemoTool { toolViewId: "timeline"; caption: "时间线 · 最近变更" } }
    Component { id: outlineContent; DemoTool { toolViewId: "outline"; caption: "大纲 · 结构导航" } }
    Component { id: searchContent; DemoTool { toolViewId: "search"; caption: "搜索 · 工作区" } }
    Component { id: propertiesContent; DemoTool { toolViewId: "properties"; caption: "属性 · 当前对象" } }
    Component { id: inspectContent; DemoTool { toolViewId: "inspect"; caption: "检查器 · 运行信息" } }
    Component { id: outputContent; DemoTool { toolViewId: "output"; caption: "输出 · 调试记录" } }
    Component { id: problemsContent; DemoTool { toolViewId: "problems"; caption: "问题 · 诊断结果" } }
    Component.onCompleted: {
        const refresh = [{id: "refresh", text: qsTr("刷新"), glyph: "↻", alwaysVisible: false, priority: 10}]
        dock.registerTool({id: "files", title: "文件", icon: "folder", defaultArea: "left", defaultGroup: "explorer", groupTitle: "资源管理器", groupIcon: "folder", actions: refresh}, filesContent)
        dock.registerTool({id: "timeline", title: "时间线", defaultArea: "left", defaultGroup: "explorer", actions: refresh}, timelineContent)
        dock.registerTool({id: "outline", title: "大纲", defaultArea: "left", defaultGroup: "explorer", defaultCollapsed: true, actions: refresh}, outlineContent)
        dock.registerTool({id: "search", title: "搜索", icon: "search", defaultArea: "left", actions: refresh}, searchContent)
        dock.registerTool({id: "properties", title: "属性", icon: "settings", defaultArea: "right", actions: refresh}, propertiesContent)
        dock.registerTool({id: "inspect", title: "检查器", icon: "info", defaultArea: "right", actions: refresh}, inspectContent)
        dock.registerTool({id: "output", title: "输出", icon: "terminal", defaultArea: "bottom", actions: refresh}, outputContent)
        dock.registerTool({id: "problems", title: "问题", icon: "info", defaultArea: "bottom", actions: refresh}, problemsContent)
        dock.initialize()
        if (!selfTestMode && restoreSavedLayout) dock.load()
    }
    onClosing: { if (!selfTestMode) dock.save() }
    header: Rectangle {
        height: 45; color: DK.Theme.neutralDisabled
        Text { x: 16; height: parent.height; text: "M   /   WORKBENCH KIT"; color: DK.Theme.neutralText; font.pixelSize: 12; font.letterSpacing: 1.5; verticalAlignment: Text.AlignVCenter }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            DK.Button { height: 28; text: qsTr("浮动时间线"); onClicked: dock.floatItem("view", "timeline") }
            DK.Button { height: 28; text: qsTr("切换主题"); onClicked: DK.Theme.themeId = DK.Theme.isLight ? "dark" : "light" }
            DK.Button { height: 28; text: qsTr("重置布局"); onClicked: dock.resetLayout() }
        }
    }
    Workbench {
        id: bench
        anchors.fill: parent
        controller: dock
        Rectangle {
            anchors.fill: parent
            color: DK.Theme.neutralDisabled
            Column {
                anchors.centerIn: parent
                width: Math.max(80, parent.width - 70)
                spacing: 17
                Text { text: "WorkbenchKit"; font.pixelSize: 32; font.weight: Font.Light; color: DK.Theme.neutralText; width: parent.width; horizontalAlignment: Text.AlignHCenter }
                Text { text: qsTr("中央内容由业务提供，Dock 不管理中央标签页"); color: DK.Theme.neutralTextMuted; font.pixelSize: 12; width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter }
                Rectangle { width: parent.width; height: 1; color: DK.Theme.neutralBorder }
                Text {
                    width: parent.width; wrapMode: Text.Wrap; lineHeight: 1.6
                    color: DK.Theme.neutralTextMuted; font.pixelSize: 12
                    text: qsTr("拖动视图标题：拆出 / 合并 / 排序\n拖动工具组标题或左侧图标：整体移动\n放到四边：拆分；中心：合并；顶部：加入入口\n拖出窗口：浮动；Esc：取消\n更多菜单：回停靠、移动、隐藏与恢复")
                }
            }
        }
    }
    footer: Rectangle {
        height: 26; color: DK.Theme.neutralDisabled
        Text { id: status; x: 12; height: parent.height; width: parent.width - 24; text: qsTr("就绪 · 工具视图状态在移动和隐藏后保留"); color: DK.Theme.neutralTextMuted; font.pixelSize: 11; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter }
    }
}
