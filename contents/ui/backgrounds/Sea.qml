import QtQuick
import "pieces/moonlit-sea.mjs" as Piece

Item {
    id: scene

    // Set by main.qml
    property real mx: -1000
    property real my: -1000

    readonly property var meta: Piece.meta
    readonly property var draw: Piece.create()
    readonly property int fps: Math.min(meta.fps, 15)
    property real time: 0

    // Cover the whole screen, cropping whatever overflows
    readonly property real cellW: Math.max(width / meta.cols, height / (meta.rows * 2))
    readonly property real cellH: cellW * 2

    Canvas {
        id: canvas
        anchors.centerIn: parent
        width: scene.cellW * scene.meta.cols
        height: scene.cellH * scene.meta.rows

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()

            // Cursor position in cell units (canvas.x/y account for the cropping)
            const pointer = scene.mx <= -1000 ? null : {
                x: (scene.mx - canvas.x) / scene.cellW,
                y: (scene.my - canvas.y) / scene.cellH
            }
            const frame = scene.draw(scene.time, pointer)
            const plain = typeof frame === "string"
            const text = (plain ? frame : frame.text).split("\n")
            const keys = plain ? [] : frame.color.split("\n")
            const density = { "░": 0.25, "▒": 0.5, "▓": 0.75, "█": 1 }
            const w = scene.cellW, h = scene.cellH

            ctx.font = h + "px monospace"
            ctx.textBaseline = "top"

            for (let y = 0; y < text.length; y++) {
                const line = text[y]
                const colors = keys[y] || ""
                for (let x = 0; x < line.length; ) {
                    const c = line[x]
                    const k = colors[x]
                    // Group identical neighbours into one draw call
                    let n = 1
                    while (x + n < line.length && line[x + n] === c && colors[x + n] === k)
                        n++

                    if (c !== " ") {
                        ctx.fillStyle = scene.meta.palette[k] || "#ffffff"
                        if (density[c]) {
                            ctx.globalAlpha = density[c]
                            const x0 = Math.round(x * w), y0 = Math.round(y * h)
                            ctx.fillRect(x0, y0, Math.round((x + n) * w) - x0, Math.round((y + 1) * h) - y0)
                            ctx.globalAlpha = 1
                        } else {
                            for (let i = 0; i < n; i++)
                                ctx.fillText(c, (x + i) * w, y * h)
                        }
                    }
                    x += n
                }
            }
        }
    }

    Timer {
        interval: 1000 / scene.fps
        running: true
        repeat: true
        onTriggered: {
            scene.time += interval / 1000
            canvas.requestPaint()
        }
    }
}
