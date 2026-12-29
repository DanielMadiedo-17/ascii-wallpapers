import QtQuick

Item {
    id: scene

    // Set by main.qml
    property real mx: -1000
    property real my: -1000

    // Flower shapes, in the coordinates of a 1024x1024 drawing
    readonly property var petals: [
        [380,66, 410,66, 470,90, 510,130, 510,192, 470,196, 385,160],
        [522,96, 570,60, 628,48, 640,70, 632,140, 562,186, 522,192],
        [322,228, 375,195, 440,188, 507,214, 507,250, 420,276, 370,272, 325,250],
        [526,214, 580,190, 650,190, 718,232, 660,272, 570,276, 526,250],
        [415,274, 508,256, 505,295, 460,325, 405,334],
        [524,256, 625,276, 635,338, 560,334, 522,295]
    ]
    readonly property var leaves: [
        [205,520, 290,478, 350,472, 430,495, 480,535, 505,610, 460,590, 390,525, 300,510],
        [538,665, 575,625, 650,608, 730,640, 815,663, 660,668, 600,650, 560,708, 540,708],
        [290,772, 340,745, 420,730, 490,742, 505,800, 470,772, 380,770]
    ]

    function inside(p, x, y) {
        let hit = false
        for (let i = 0, j = p.length - 2; i < p.length; j = i, i += 2) {
            if ((p[i+1] > y) !== (p[j+1] > y) &&
                x < (p[j] - p[i]) * (y - p[i+1]) / (p[j+1] - p[i+1]) + p[i])
                hit = !hit
        }
        return hit
    }

    // Repeatable "random" number from 0 to 1
    function noise(x, y) {
        const v = Math.sin(x * 12.9898 + y * 78.233) * 43758.5453
        return v - Math.floor(v)
    }

    function drawFlower(ctx, centerX, baseY, s) {
        function dot(x, y, color, size) {
            ctx.fillStyle = color
            ctx.fillRect(centerX + (x - 515) * s, baseY + (y - 1000) * s,
                         Math.max(1, size * s), Math.max(1, size * s))
        }

        // Stem, with more gaps toward the bottom
        for (let y = 300; y < 1000; y += 7)
            for (let x = 511; x <= 520; x += 9)
                if (noise(x, y) > (y - 450) / 1200)
                    dot(x, y, "#48f0b8", 4.5)

        // Leaves: sparse dots
        for (const leaf of leaves)
            for (let y = 460; y < 810; y += 7)
                for (let x = 200; x < 820; x += 7)
                    if (noise(x, y) > 0.45 && inside(leaf, x, y))
                        dot(x, y, "#48f0c8", 3 + 3 * noise(y, x))

        // Petals: dense dots, yellow in the middle and teal at the edges
        for (let y = 45; y < 340; y += 6) {
            for (let x = 320; x < 720; x += 6) {
                if (!petals.some(p => inside(p, x, y)))
                    continue
                const d = Math.hypot(x - 515, (y - 215) * 1.3)
                const t = Math.max(0, Math.min(1, (d - 40) / 130))
                dot(x, y, Qt.rgba(0.98 - 0.70 * t, 0.94, 0.38 + 0.37 * t, 1), 4)
            }
        }
    }

    // Drawn once, and again only if the screen size changes
    Canvas {
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const s = Math.min(height * 0.8 / 955, width / 1800)
            const spots = [[0.2, 0.82], [0.5, 1.0], [0.8, 0.9]]  // x position, size
            for (const f of spots)
                scene.drawFlower(ctx, width * f[0], height * 0.97, s * f[1])
        }
    }

    Item {
        id: bee

        property real px: scene.width / 2
        property real py: scene.height / 4
        property real vx: 0
        property real vy: 0
        property real time: 0
        property bool facingLeft: false

        x: px + Math.sin(time * 3.1) * 12
        y: py + Math.cos(time * 4.3) * 9

        // w = wing, y = yellow, k = dark stripe, e = eye
        readonly property var art: [
            "....www.......",
            "...wwwww......",
            "....wwww......",
            ".....www......",
            "..yykkyykkyy..",
            ".yyykkyykkyey.",
            "kyyykkyykkyyy.",
            ".yyykkyykkyy..",
            "..yykkyykk...."
        ]
        readonly property var colors: ({ w: "#d8f8ff", y: "#ffd830", k: "#705818", e: "#ffffff" })
        readonly property var dots: {
            const list = []
            art.forEach((row, r) => {
                for (let c = 0; c < row.length; c++)
                    if (row[c] !== ".")
                        list.push({ c: c, r: r, k: row[c] })
            })
            return list
        }

        // Centered on the bee's position, mirrored when flying left
        Item {
            x: -35
            y: -22
            width: 70
            height: 45
            transform: Scale { origin.x: 35; xScale: bee.facingLeft ? -1 : 1 }

            Repeater {
                model: bee.dots
                Rectangle {
                    required property var modelData
                    x: modelData.c * 5
                    y: modelData.r * 5
                    width: 4
                    height: 4
                    radius: 2
                    color: bee.colors[modelData.k]
                    opacity: modelData.k === "w" && Math.floor(bee.time * 15) % 2 ? 0.35 : 1
                }
            }
        }

        Timer {
            interval: 33
            running: true
            repeat: true
            onTriggered: {
                const dt = 0.033
                const seen = scene.mx >= 0
                const tx = seen ? scene.mx : scene.width / 2
                const ty = seen ? scene.my : scene.height / 4

                // Lower the 6 for a lazier bee; lower the 3 for more overshoot
                bee.vx += ((tx - bee.px) * 6 - bee.vx * 3) * dt
                bee.vy += ((ty - bee.py) * 6 - bee.vy * 3) * dt
                bee.px += bee.vx * dt
                bee.py += bee.vy * dt
                bee.time += dt

                if (Math.abs(bee.vx) > 20)
                    bee.facingLeft = bee.vx < 0
            }
        }
    }
}
