import QtQuick
import QtQuick.Controls

// Markdown 源码编辑器
TextArea {
    id: root
    property var document
    selectByMouse: true
    persistentSelection: true
    wrapMode: TextEdit.NoWrap
    font.family: "Cascadia Code, Consolas, monospace"
    font.pixelSize: 14
    color: "#243632"
    selectionColor: "#CBE7DE"
    text: document ? document.markdown : ""
    onTextChanged: {
        if (!document || text === document.markdown) return
        const old = document.markdown
        let p = 0
        while (p < old.length && p < text.length && old[p] === text[p]) ++p
        let a = old.length, b = text.length
        while (a > p && b > p && old[a - 1] === text[b - 1]) { --a; --b }
        document.replace(p, a, text.slice(p, b))
    }
}
