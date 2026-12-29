import QtQuick

// Shared grid. A background only has to supply glyph(distance) and a color.
Item {
    id: grid

    property real mx: -1000
    property real my: -1000
    property color textColor: "lime"
    property var glyph: function(d) { return "." }

    readonly property real cw: fm.advanceWidth("M")
    readonly property real ch: fm.height

    FontMetrics { id: fm; font.family: "monospace"; font.pixelSize: 16 }

    function line(row) {
        let s = ""
        const cols = Math.ceil(width / cw)
        for (let col = 0; col < cols; col++)
            s += glyph(Math.hypot((col + 0.5) * cw - mx, (row + 0.5) * ch - my))
        return s
    }

    Column {
        Repeater {
            model: Math.ceil(grid.height / grid.ch)
            Text {
                required property int index
                text: grid.line(index)
                textFormat: Text.PlainText
                font: fm.font
                color: grid.textColor
                height: grid.ch
            }
        }
    }
}
