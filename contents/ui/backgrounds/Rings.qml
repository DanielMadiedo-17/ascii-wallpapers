import QtQuick
import ".."

AsciiGrid {
    textColor: "#b070ff"
    glyph: function(d) {
        return d < 220 ? "O0o. "[Math.floor(d / 14) % 5] : " "
    }
}
