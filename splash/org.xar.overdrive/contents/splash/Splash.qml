/*
    Overdrive — KDE Plasma 6 splash screen
    A game-HUD boot: targeting rings spin up, a systemd-style log types out,
    a segmented gauge tracks real ksplash progress, RGB-split glitch accents,
    and the session starts with a CRT power-off collapse.

    Pure QtQuick + QtQuick.Shapes. One clock (root.t) drives everything.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    color: "#040405"

    property int stage: 1
    property real t: 0
    property bool externalClock: false
    property real progress: 0
    property real outroStart: -1

    readonly property real u: Math.max(540, Math.min(width, height)) / 1080
    readonly property real cx: width / 2
    readonly property real cy: height * 0.45
    readonly property real rr: 170 * u
    readonly property color accent: "#ff2b45"
    readonly property color accentSoft: "#ff6b7d"
    readonly property color ice: "#e9eef5"
    readonly property real outro: outroStart < 0 ? 0 : clamp((t - outroStart) / 0.95, 0, 1)

    function clamp(x, a, b) { return Math.max(a, Math.min(b, x)) }
    function seg(a, b) { return clamp((t - a) / (b - a), 0, 1) }
    function easeOut(x) { return 1 - Math.pow(1 - x, 3) }
    function easeOutExpo(x) { return x >= 1 ? 1 : 1 - Math.pow(2, -10 * x) }
    function easeInOut(x) { return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2 }
    function easeIn(x) { return x * x * x }
    function hash(n) { var s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s) }
    // glitch intensity: two scripted bursts + rare random flicks
    readonly property real glitch: {
        var g = Math.exp(-Math.pow((t - 0.95) / 0.10, 2)) + 0.7 * Math.exp(-Math.pow((t - 2.05) / 0.06, 2))
        var slot = Math.floor(t * 9)
        if (t > 2.5 && hash(slot * 3.7) > 0.93) g += 0.35
        return clamp(g, 0, 1)
    }
    readonly property real jitter: (hash(Math.floor(t * 48)) - 0.5) * 2   // -1..1, changes per "frame"
    // boot flicker: the HUD stutters on like a powering monitor
    readonly property real power: {
        if (t < 0.25) return 0
        if (t < 0.55) return hash(Math.floor(t * 30)) > 0.45 ? 0.9 : 0.15
        return 1
    }

    function tick(dt) {
        t += dt
        var real = clamp((stage - 1) / 4, 0, 1)
        var creep = 0.6 * (1 - Math.exp(-t / 4.5))
        progress += (Math.max(real, creep) - progress) * Math.min(1, dt * (outroStart >= 0 ? 9 : 3.5))
        if (stage >= 5 && outroStart < 0)
            outroStart = Math.max(t, 2.6)
    }
    FrameAnimation { running: !root.externalClock; onTriggered: root.tick(Math.min(frameTime, 0.05)) }

    // ── everything inside collapses like a CRT on the way out ───────────────
    Item {
        id: screen
        anchors.fill: parent
        readonly property real squashY: 1 - 0.995 * root.easeIn(root.clamp((root.outro - 0.3) / 0.4, 0, 1))
        readonly property real squashX: 1 - root.easeIn(root.clamp((root.outro - 0.62) / 0.3, 0, 1))
        transform: Scale { origin.x: root.width / 2; origin.y: root.height / 2; xScale: screen.squashX; yScale: screen.squashY }
        opacity: root.power

        // vignette glow
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: root.cx; centerY: root.cy; focalX: centerX; focalY: centerY
                    centerRadius: Math.max(root.width, root.height) * 0.6
                    GradientStop { position: 0.0; color: Qt.rgba(0.35, 0.04, 0.08, 0.55 + 0.05 * Math.sin(root.t * 2)) }
                    GradientStop { position: 0.5; color: Qt.rgba(0.10, 0.02, 0.03, 0.4) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                PathRectangle { x: 0; y: 0; width: root.width; height: root.height }
            }
        }

        // perspective floor grid, scrolling toward the viewer
        Item {
            id: floor
            anchors.fill: parent
            readonly property real hz: root.height * 0.70
            opacity: root.easeOut(root.seg(0.5, 1.6)) * 0.55
            clip: true
            Repeater {   // horizontal lines, exponentially spaced
                model: 14
                Rectangle {
                    readonly property real depth: ((index + (root.t * 0.9) % 1) / 14)
                    readonly property real p: Math.pow(depth, 2.2)
                    y: floor.hz + p * (root.height - floor.hz)
                    width: root.width; height: Math.max(1, 1.5 * root.u * (0.4 + p))
                    opacity: p
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: root.accent }
                        GradientStop { position: 1.0; color: "transparent" } }
                }
            }
            Repeater {   // converging verticals
                model: 25
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Qt.rgba(1, 0.17, 0.27, 0.35 * (1 - Math.abs(index - 12) / 13))
                        strokeWidth: 1.2 * root.u
                        startX: root.cx + (index - 12) * 18 * root.u; startY: floor.hz
                        PathLine { x: root.cx + (index - 12) * 260 * root.u; y: root.height }
                    }
                }
            }
            Rectangle {  // horizon line
                y: floor.hz; width: root.width; height: 1.5 * root.u
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: root.accentSoft }
                    GradientStop { position: 1.0; color: "transparent" } }
            }
        }

        // ── reticle ─────────────────────────────────────────────────────────
        Item {
            id: reticle
            anchors.fill: parent
            readonly property real d1: root.easeOutExpo(root.seg(0.55, 1.6))
            readonly property real d2: root.easeOutExpo(root.seg(0.75, 1.9))
            readonly property real d3: root.easeOutExpo(root.seg(0.95, 2.1))
            readonly property real spinUp: root.easeOutExpo(root.seg(0.5, 2.4))
            readonly property real burst: 1 + 0.5 * root.easeOut(root.outro)

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                // outer broken ring: three heavy segments, spinning clockwise
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.accent
                    strokeWidth: 7 * root.u; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 1.30 * reticle.burst; radiusY: radiusX
                        startAngle: -200 * (1 - reticle.spinUp) + root.t * 28; sweepAngle: 78 * reticle.d1 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.accent
                    strokeWidth: 7 * root.u; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 1.30 * reticle.burst; radiusY: radiusX
                        startAngle: 120 - 200 * (1 - reticle.spinUp) + root.t * 28; sweepAngle: 78 * reticle.d1 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.accent
                    strokeWidth: 7 * root.u; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 1.30 * reticle.burst; radiusY: radiusX
                        startAngle: 240 - 200 * (1 - reticle.spinUp) + root.t * 28; sweepAngle: 78 * reticle.d1 }
                }
                // tick ring, counter-rotating
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.rgba(0.91, 0.93, 0.96, 0.5)
                    strokeWidth: 10 * root.u
                    strokeStyle: ShapePath.DashLine; dashPattern: [0.12, 1.6]
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 1.12 * reticle.burst; radiusY: radiusX
                        startAngle: 90 - root.t * 14; sweepAngle: 360 * reticle.d2 }
                }
                // thin full circle
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.rgba(1, 0.42, 0.49, 0.45)
                    strokeWidth: 1.4 * root.u
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 0.98 * reticle.burst; radiusY: radiusX
                        startAngle: -90; sweepAngle: -360 * reticle.d2 }
                }
                // progress track + value
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.rgba(1, 1, 1, 0.07)
                    strokeWidth: 14 * root.u; capStyle: ShapePath.FlatCap
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 0.80; radiusY: radiusX
                        startAngle: 135; sweepAngle: 270 * reticle.d3 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: root.ice
                    strokeWidth: 14 * root.u; capStyle: ShapePath.FlatCap
                    strokeStyle: ShapePath.DashLine; dashPattern: [0.55, 0.18]
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 0.80; radiusY: radiusX
                        startAngle: 135; sweepAngle: Math.max(0.1, 270 * root.progress * reticle.d3) }
                }
                // outer side brackets
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.rgba(0.91, 0.93, 0.96, 0.75)
                    strokeWidth: 2 * root.u
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * (1.55 + 0.6 * (1 - reticle.d1)) * reticle.burst; radiusY: radiusX
                        startAngle: 160; sweepAngle: 40 * reticle.d1 }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.rgba(0.91, 0.93, 0.96, 0.75)
                    strokeWidth: 2 * root.u
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * (1.55 + 0.6 * (1 - reticle.d1)) * reticle.burst; radiusY: radiusX
                        startAngle: -20; sweepAngle: 40 * reticle.d1 }
                }
            }

            // radar sweep wedge inside the gauge
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                opacity: 0.55 * reticle.d3
                transform: Rotation { origin.x: root.cx; origin.y: root.cy; angle: root.t * 140 }
                ShapePath {
                    strokeWidth: -1
                    fillGradient: ConicalGradient {
                        centerX: root.cx; centerY: root.cy; angle: 0
                        GradientStop { position: 0.00; color: Qt.rgba(1, 0.17, 0.27, 0.55) }
                        GradientStop { position: 0.12; color: Qt.rgba(1, 0.17, 0.27, 0.0) }
                        GradientStop { position: 1.00; color: Qt.rgba(1, 0.17, 0.27, 0.0) }
                    }
                    startX: root.cx; startY: root.cy
                    PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.rr * 0.70; radiusY: radiusX; startAngle: -45; sweepAngle: 45; moveToStart: false }
                    PathLine { x: root.cx; y: root.cy }
                }
            }

            // centre readout
            Column {
                x: root.cx - width / 2; y: root.cy - height / 2 - 6 * root.u
                opacity: reticle.d3
                spacing: -4 * root.u
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.RichText
                    text: ("00" + Math.round(root.progress * 100)).slice(-3)
                          + "<span style='font-size:" + Math.round(26 * root.u) + "px; color:#ff2b45'>%</span>"
                    color: root.ice
                    font.family: "JetBrains Mono"; font.weight: Font.Bold
                    font.pixelSize: 64 * root.u
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.outroStart >= 0 ? "ENGAGE" : "SYNC"
                    color: root.accentSoft
                    font.family: "JetBrains Mono"; font.pixelSize: 13 * root.u; font.letterSpacing: 6 * root.u
                }
            }
        }

        // ── title with RGB-split glitch + decode ────────────────────────────
        Item {
            id: title
            readonly property string word: "XAR11TO"
            readonly property string glyphs: "#$%&@!?/\\<>[]{}=+*01"
            readonly property int locked: Math.floor(root.clamp((root.t - 1.15) / 0.9, 0, 1) * word.length)
            readonly property string shown: {
                var s = ""
                for (var i = 0; i < word.length; ++i)
                    s += i < locked ? word.charAt(i) : glyphs.charAt(Math.floor(root.hash(i * 7 + Math.floor(root.t * 22)) * glyphs.length))
                return s
            }
            x: root.cx; y: root.cy + root.rr * 1.78
            opacity: root.easeOut(root.seg(1.0, 1.4))
            Repeater {
                model: [ { c: "#ff2040", dx: -1 }, { c: "#20e0ff", dx: 1 }, { c: "#f2f5fa", dx: 0 } ]
                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: modelData.dx * (2 + 14 * root.glitch) * root.u * (0.5 + 0.5 * root.jitter)
                    anchors.verticalCenterOffset: modelData.dx * root.glitch * 3 * root.u * root.jitter
                    text: title.shown
                    color: modelData.c
                    opacity: modelData.dx === 0 ? 1 : 0.55 + 0.4 * root.glitch
                    font.family: "JetBrains Mono"; font.weight: Font.ExtraBold
                    font.pixelSize: 44 * root.u; font.letterSpacing: 16 * root.u
                }
            }
        }

        // segmented gauge under the name
        Row {
            id: gauge
            readonly property int n: 40
            x: root.cx - width / 2; y: root.cy + root.rr * 2.12
            spacing: 4 * root.u
            opacity: root.easeOut(root.seg(1.4, 1.9))
            Repeater {
                model: gauge.n
                Rectangle {
                    readonly property real lit: root.clamp(root.progress * gauge.n - index, 0, 1)
                    readonly property bool head: lit > 0 && lit < 1
                    width: 9 * root.u; height: 16 * root.u
                    color: lit > 0.999 ? (index > gauge.n * 0.85 ? root.accent : root.ice)
                         : head ? Qt.rgba(1, 0.17, 0.27, 0.5 + 0.5 * Math.sin(root.t * 22))
                         : Qt.rgba(1, 1, 1, 0.08)
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.35, 0, 0,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
                }
            }
        }

        // ── boot log, bottom-left ───────────────────────────────────────────
        Column {
            id: log
            readonly property var lines: [
                "Reached target Local File Systems.",
                "Mounted /mnt/games.",
                "Loaded nvidia 595.104.02 (open, PRIME offload).",
                "Started NetworkManager.",
                "Started warp-svc.service.",
                "Started PipeWire Multimedia Service.",
                "Started Flatpak system helper.",
                "Started Waydroid Container Manager.",
                "Reached target Graphical Interface.",
                "Starting KWin Wayland compositor...",
                "Starting Plasma workspace...",
                "Restored session for xar11to."
            ]
            readonly property real cursorF: root.clamp((root.t - 0.8) * 3.2, 0, lines.length * Math.max(0.35, root.progress + 0.15))
            readonly property int shownCount: Math.min(lines.length, Math.floor(cursorF) + 1)
            readonly property int first: Math.max(0, shownCount - 8)
            x: 56 * root.u; y: root.height - 56 * root.u - height
            spacing: 5 * root.u
            opacity: root.easeOut(root.seg(0.8, 1.2))
            Repeater {
                model: 8
                Row {
                    readonly property int li: log.first + index
                    readonly property bool exists: li < log.shownCount
                    readonly property bool typing: li === log.shownCount - 1 && log.cursorF < log.lines.length
                    readonly property int chars: typing ? Math.floor((log.cursorF - Math.floor(log.cursorF)) * 1.6 * log.lines[li].length) : 999
                    visible: exists
                    spacing: 10 * root.u
                    opacity: 0.45 + 0.55 * (index + 1) / 8
                    Text {
                        text: "[  OK  ]"
                        color: root.accent
                        font.family: "JetBrains Mono"; font.pixelSize: 13 * root.u; font.weight: Font.Bold
                    }
                    Text {
                        text: parent.exists ? log.lines[parent.li].substring(0, parent.chars) + (parent.typing && Math.floor(root.t * 4) % 2 ? "▌" : "") : ""
                        color: Qt.rgba(0.91, 0.93, 0.96, 0.85)
                        font.family: "JetBrains Mono"; font.pixelSize: 13 * root.u
                    }
                }
            }
        }

        // ── telemetry, bottom-right ─────────────────────────────────────────
        Column {
            anchors.right: parent.right; anchors.rightMargin: 56 * root.u
            y: root.height - 56 * root.u - height
            spacing: 8 * root.u
            opacity: root.easeOut(root.seg(1.3, 1.8))
            Repeater {
                model: [
                    { k: "GPU", v: "RTX 4050 · OFFLOAD" },
                    { k: "IGP", v: "i915 · DISPLAY" },
                    { k: "AUD", v: "48 kHz · PIPEWIRE" },
                    { k: "NET", v: "WARP" }
                ]
                Row {
                    anchors.right: parent.right
                    spacing: 12 * root.u
                    Text { text: modelData.v; color: Qt.rgba(0.91, 0.93, 0.96, 0.8); font.family: "JetBrains Mono"; font.pixelSize: 13 * root.u }
                    Row {
                        spacing: 2 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: 6
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: 3 * root.u
                                height: (3 + 9 * (0.5 + 0.5 * Math.sin(root.t * (5 + index * 1.7) + index * 2))) * root.u
                                color: index > 3 ? root.accent : root.ice
                                opacity: 0.85
                            }
                        }
                    }
                    Text { text: modelData.k; color: root.accent; font.family: "JetBrains Mono"; font.weight: Font.Bold; font.pixelSize: 13 * root.u; width: 34 * root.u; horizontalAlignment: Text.AlignRight }
                }
            }
        }

        // ── screen-corner brackets ──────────────────────────────────────────
        Repeater {
            model: 4
            Item {
                readonly property real k: root.easeOutExpo(root.seg(0.6 + index * 0.06, 1.5))
                readonly property real m: (28 + 40 * (1 - k)) * root.u
                readonly property bool isRight: index % 2 === 1
                readonly property bool isBottom: index > 1
                x: isRight ? root.width - m : m
                y: isBottom ? root.height - m : m
                opacity: k
                Rectangle { x: parent.isRight ? -width : 0; y: parent.isBottom ? -height : 0; width: 46 * root.u; height: 2 * root.u; color: root.ice }
                Rectangle { x: parent.isRight ? -width : 0; y: parent.isBottom ? -height : 0; width: 2 * root.u; height: 46 * root.u; color: root.ice }
            }
        }

        // header strip
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 40 * root.u
            text: "NIXOS  //  SESSION " + (root.outroStart >= 0 ? "LIVE" : "BOOT")
            color: Qt.rgba(0.91, 0.93, 0.96, 0.6)
            font.family: "JetBrains Mono"; font.pixelSize: 12 * root.u; font.letterSpacing: 5 * root.u
            opacity: root.easeOut(root.seg(1.2, 1.7))
        }

        // scan bar sweeping down
        Rectangle {
            width: root.width; height: 120 * root.u
            y: ((root.t * 0.45) % 1.3) * root.height - height
            opacity: 0.035
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: "#ffffff" }
            }
        }

        // glitch slices: horizontal bands displaced during bursts
        Repeater {
            model: 5
            Rectangle {
                readonly property real r: root.hash(index * 11 + Math.floor(root.t * 30))
                visible: root.glitch > 0.15
                y: r * root.height; x: (root.hash(index + Math.floor(root.t * 30)) - 0.5) * 80 * root.u * root.glitch
                width: root.width; height: (2 + root.hash(index * 5) * 14) * root.u
                color: index % 2 ? Qt.rgba(1, 0.13, 0.25, 0.35) : Qt.rgba(0.12, 0.88, 1, 0.25)
                opacity: root.glitch
            }
        }

        // scanlines (static, painted once)
        Canvas {
            anchors.fill: parent
            opacity: 0.35
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.fillStyle = "rgba(0,0,0,0.55)"
                for (var y = 0; y < height; y += 3) ctx.fillRect(0, y, width, 1)
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }
    }

    // CRT collapse: the bright line, then the dot
    Rectangle {
        readonly property real lineK: root.clamp((root.outro - 0.55) / 0.35, 0, 1)
        visible: root.outro > 0.55 && root.outro < 1
        anchors.centerIn: parent
        width: root.width * (1 - root.easeIn(root.clamp((root.outro - 0.62) / 0.3, 0, 1))) + 6 * root.u
        height: 3 * root.u
        radius: height
        color: "#ffffff"
        opacity: Math.sin(Math.PI * lineK) * 0.9 + (root.outro > 0.85 ? 0.6 * (1 - root.outro) * 6 : 0)
    }
}
