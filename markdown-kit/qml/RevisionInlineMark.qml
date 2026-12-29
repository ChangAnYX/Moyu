import QtQuick

// 在正文中标出修改范围；插入位置用竖线标记。
Item {
    id: root
    required property var editor
    required property int sourceStart
    required property int sourceLength
    required property int layoutSerial
    property string beforeText: ""

    readonly property rect firstRect: {
        const serial = layoutSerial
        return editor.rectAt(sourceStart)
    }
    readonly property rect lastRect: {
        const serial = layoutSerial
        return editor.rectAt(sourceStart + sourceLength)
    }
    x: firstRect.x
    y: firstRect.y
    width: sourceLength === 0 ? 3 : (lastRect.y === firstRect.y
                                      ? Math.max(3, lastRect.x - firstRect.x)
                                      : Math.max(3, editor.width - firstRect.x))
    height: Math.max(2, firstRect.height)
    z: 1

    Rectangle {
        anchors.fill: parent
        radius: 2
        color: root.sourceLength === 0 ? "#225C50" : "#EAC9C1"
        opacity: 0.38
        border.color: root.sourceLength === 0 ? "#225C50" : "#A44731"
        border.width: root.sourceLength === 0 ? 2 : 1
    }
}
