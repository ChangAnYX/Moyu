pragma Singleton

import QtQuick
import "IconCatalog.js" as IconCatalog

FontLoader {
    source: Qt.resolvedUrl("fonts/SegoeFluentIcons.ttf")

    readonly property var codepoints: IconCatalog.codepoints

    function glyph(name) {
        if (!name)
            return ""
        const key = name[0].toLowerCase() + name.slice(1)
        const codepoint = codepoints[key]
        return codepoint === undefined ? "" : String.fromCharCode(codepoint)
    }
}
