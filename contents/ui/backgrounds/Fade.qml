import QtQuick
import ".."

AsciiGrid {
    textColor: "lime"
    glyph: function(d) {
        const ramp = "@#*+=-:."
        return d < 150 ? ramp[Math.floor(d / 150 * ramp.length)] : "."
    }
}
