/*
    Sakura — KDE Plasma 6 splash screen
    An anime dusk: banded moon, cel-shaded clouds, a torii on the hill and a
    cherry branch shedding petals into the wind. Paper lanterns strung from
    the branch light up one by one as the session loads; the exit is a petal
    storm.

    Petals live on three depth layers (distant, mid-air, soft-focus close-ups),
    fall with a leaf's zig-zag, tumble in 3D with lit fronts and darker backs,
    and ride a wind that swells and gusts.

    Pure QtQuick + QtQuick.Shapes, vector everywhere (CurveRenderer, curve-
    rendered text), so it stays sharp at any resolution or scale factor.
    One clock (root.t) drives everything.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    color: "#06040f"

    property int stage: 1
    property real t: 0
    property bool externalClock: false
    property real progress: 0
    property real outroStart: -1

    readonly property real u: Math.max(540, Math.min(width, height)) / 1080
    readonly property real outro: outroStart < 0 ? 0 : clamp((t - outroStart) / 1.2, 0, 1)
    readonly property real intro: easeOutExpo(seg(0.0, 2.0))
    readonly property real pan: (1 - intro) * -70 * u      // camera tilts down into the scene

    // wind, integrated: steady breeze that swells, plus a gust around 3 s.
    // Petal x positions use W(t) instead of t, so they all feel the same air.
    readonly property real windW: t + 1.5 * (1 - Math.cos(0.45 * t)) + 1.4 * (tanh((t - 3.2) * 1.2) + 1)
    readonly property real windNow: 1 + 0.675 * Math.sin(0.45 * t) + 1.68 * (1 - Math.pow(tanh((t - 3.2) * 1.2), 2))

    function clamp(x, a, b) { return Math.max(a, Math.min(b, x)) }
    function seg(a, b) { return clamp((t - a) / (b - a), 0, 1) }
    function easeOut(x) { return 1 - Math.pow(1 - x, 3) }
    function easeIn(x) { return x * x * x }
    function easeOutExpo(x) { return x >= 1 ? 1 : 1 - Math.pow(2, -10 * x) }
    function easeInOut(x) { return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2 }
    function easeOutBack(x) { var c1 = 1.8, c3 = c1 + 1; return 1 + c3 * Math.pow(x - 1, 3) + c1 * Math.pow(x - 1, 2) }
    function tanh(x) { var e = Math.exp(2 * Math.max(-20, Math.min(20, x))); return (e - 1) / (e + 1) }
    function hash(n) { var s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s) }
    function wrap(x, m) { return ((x % m) + m) % m }
    function starPts(R, r) {
        var p = []
        for (var i = 0; i <= 8; ++i) {
            var a = i * Math.PI / 4 - Math.PI / 2, rad = i % 2 ? r : R
            p.push(Qt.point(Math.cos(a) * rad, Math.sin(a) * rad))
        }
        return p
    }
    function hillPts(seed, base, amp) {
        var pts = [], n = 120
        for (var i = 0; i <= n; ++i) {
            var x = i / n
            var y = base
                    - amp * (0.55 * Math.sin(x * 3.1 + seed) + 0.30 * Math.sin(x * 7.3 + seed * 2.1) + 0.15 * Math.sin(x * 13.7 + seed * 0.7))
            pts.push(Qt.point(x * width, y * height))
        }
        pts.push(Qt.point(width, height + 10)); pts.push(Qt.point(0, height + 10)); pts.push(pts[0])
        return pts
    }
    // Catmull-Rom smoothing so limbs bend instead of kinking
    function smooth(raw) {
        var pts = []
        for (var j = 0; j < raw.length - 1; ++j) {
            var p0 = raw[Math.max(0, j - 1)], p1 = raw[j], p2 = raw[j + 1], p3 = raw[Math.min(raw.length - 1, j + 2)]
            for (var m = 0; m < 8; ++m) {
                var f = m / 8, f2 = f * f, f3 = f2 * f
                pts.push(Qt.point(
                    0.5 * (2 * p1.x + (-p0.x + p2.x) * f + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * f2 + (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * f3),
                    0.5 * (2 * p1.y + (-p0.y + p2.y) * f + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * f2 + (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * f3)))
            }
        }
        pts.push(raw[raw.length - 1])
        return pts
    }
    // A tapering limb as overlapping round-capped stroke runs (thick → thin).
    // Strokes never self-intersect the way an offset outline can on tight bends.
    function strokeRuns(raw, w0, w1, runs) {
        var pts = smooth(raw), out = [], n = pts.length - 1
        for (var r = 0; r < runs; ++r) {
            var a = Math.floor(r * n / runs), b = Math.min(n, Math.ceil((r + 1) * n / runs) + 1)
            out.push([pts.slice(a, b + 1), w0 + (w1 - w0) * (r + 0.5) / runs])
        }
        return out
    }

    // SVG path of a five-petal sakura flower of radius r (petals with notched tips)
    function flowerPath(r, turn) {
        var d = ""
        for (var i = 0; i < 5; ++i) {
            var a = turn + i * 2 * Math.PI / 5
            function p(lx, ly) {   // local petal coords (y outward) -> world
                var ox = Math.sin(a) * ly + Math.cos(a) * lx, oy = -Math.cos(a) * ly + Math.sin(a) * lx
                return (ox * r).toFixed(2) + "," + (oy * r).toFixed(2)
            }
            d += "M" + p(0, 0.08)
               + " C" + p(0.42, 0.25) + " " + p(0.52, 0.80) + " " + p(0.20, 1.0)
               + " Q" + p(0.09, 0.97) + " " + p(0, 0.86)
               + " Q" + p(-0.09, 0.97) + " " + p(-0.20, 1.0)
               + " C" + p(-0.52, 0.80) + " " + p(-0.42, 0.25) + " " + p(0, 0.08) + " Z "
        }
        return d
    }

    function tick(dt) {
        t += dt
        var real = clamp((stage - 1) / 4, 0, 1)
        var creep = 0.6 * (1 - Math.exp(-t / 4.5))
        progress += (Math.max(real, creep) - progress) * Math.min(1, dt * (outroStart >= 0 ? 9 : 3.0))
        if (stage >= 5 && outroStart < 0)
            outroStart = Math.max(t, 2.6)
    }
    FrameAnimation { running: !root.externalClock; onTriggered: root.tick(Math.min(frameTime, 0.05)) }

    // ── a sakura petal: notched tip, narrow base, true curves ───────────────
    component Petal: Shape {
        id: pet
        property real size: 16
        property real spin: 0                 // in-plane rotation, degrees
        property real tumble: 0               // 3-D flip, degrees
        property real axisX: 1
        property real axisY: 0.35
        property bool soft: false             // out-of-focus foreground petal
        property color front: "#ffc9da"
        property color back: "#f08fb2"
        readonly property real facing: Math.cos(tumble * Math.PI / 180)
        readonly property real glint: Math.pow(Math.max(0, facing), 14)
        readonly property color face: facing >= 0 ? front : back
        readonly property real s: size
        width: 0; height: 0
        transform: [
            Rotation { angle: pet.spin },
            Rotation { axis { x: pet.axisX; y: pet.axisY; z: 0 } angle: pet.tumble }
        ]
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: pet.soft ? softFill : crispFill
            startX: 0; startY: 0.50 * pet.s
            PathCubic { control1X: 0.30 * pet.s; control1Y: 0.36 * pet.s; control2X: 0.44 * pet.s; control2Y: -0.10 * pet.s; x: 0.21 * pet.s; y: -0.50 * pet.s }
            PathQuad { controlX: 0.10 * pet.s; controlY: -0.47 * pet.s; x: 0; y: -0.35 * pet.s }
            PathQuad { controlX: -0.10 * pet.s; controlY: -0.47 * pet.s; x: -0.21 * pet.s; y: -0.50 * pet.s }
            PathCubic { control1X: -0.44 * pet.s; control1Y: -0.10 * pet.s; control2X: -0.30 * pet.s; control2Y: 0.36 * pet.s; x: 0; y: 0.50 * pet.s }
        }
        LinearGradient {
            id: crispFill
            x1: 0; y1: 0.5 * pet.s; x2: 0; y2: -0.5 * pet.s
            GradientStop { position: 0.0; color: Qt.darker(pet.face, 1.12) }
            GradientStop { position: 0.45; color: pet.face }
            GradientStop { position: 1.0; color: Qt.tint(Qt.lighter(pet.face, 1.08), Qt.rgba(1, 1, 1, 0.35 + 0.5 * pet.glint)) }
        }
        RadialGradient {
            id: softFill
            centerX: 0; centerY: 0; focalX: 0; focalY: 0
            centerRadius: 0.55 * pet.s
            GradientStop { position: 0.0; color: Qt.rgba(pet.face.r, pet.face.g, pet.face.b, 0.85) }
            GradientStop { position: 0.55; color: Qt.rgba(pet.face.r, pet.face.g, pet.face.b, 0.45) }
            GradientStop { position: 1.0; color: Qt.rgba(pet.face.r, pet.face.g, pet.face.b, 0.0) }
        }
    }

    Item {
        id: world
        anchors.fill: parent
        opacity: root.easeOut(root.seg(0, 0.9))
        transform: Translate { y: root.pan }

        // ── sky ─────────────────────────────────────────────────────────────
        Rectangle {
            x: 0; y: -100 * root.u; width: root.width; height: root.height + 200 * root.u
            gradient: Gradient {
                GradientStop { position: 0.00; color: "#0f0b33" }
                GradientStop { position: 0.32; color: "#33276e" }
                GradientStop { position: 0.56; color: "#8e4f97" }
                GradientStop { position: 0.70; color: "#e98aae" }
                GradientStop { position: 0.80; color: "#ffcaa6" }
                GradientStop { position: 1.00; color: "#ffe1c2" }
            }
        }
        // stars
        Repeater {
            model: 130
            Rectangle {
                readonly property real s: (1 + Math.pow(root.hash(index + 4), 5) * 2.2) * root.u
                x: root.hash(index + 1) * root.width; y: Math.pow(root.hash(index + 2), 1.5) * root.height * 0.5
                width: s * 2; height: width; radius: width / 2
                antialiasing: true
                color: "#fff5ff"
                opacity: (1 - y / (root.height * 0.55)) * (0.55 + 0.45 * Math.sin(root.t * (2 + root.hash(index + 3) * 3) + index))
            }
        }
        Repeater {
            model: 7
            Shape {
                x: (0.06 + root.hash(index + 61) * 0.70) * root.width
                y: (0.04 + root.hash(index + 62) * 0.30) * root.height
                scale: 0.6 + 0.4 * Math.sin(root.t * (1.6 + index * 0.3) + index * 2)
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: "#ffffff"; PathPolyline { path: root.starPts(11 * root.u, 1.6 * root.u) } }
            }
        }
        // shooting star
        Item {
            readonly property real q: root.clamp((root.t - 2.1) / 0.7, 0, 1)
            visible: q > 0 && q < 1
            opacity: Math.sin(Math.PI * q)
            x: root.width * (0.15 + 0.30 * root.easeOut(q)); y: root.height * (0.08 + 0.12 * root.easeOut(q))
            rotation: 22
            Rectangle {
                x: -width; y: -height / 2; width: 220 * root.u; height: 2.5 * root.u; radius: height
                antialiasing: true
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#ffffff" } }
            }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: "#ffffff"; PathPolyline { path: root.starPts(10 * root.u, 2 * root.u) } }
            }
        }

        // ── moon with banded anime glow ─────────────────────────────────────
        Item {
            id: moon
            readonly property real r: 108 * root.u
            x: root.width * 0.70
            y: root.height * 0.37 + (1 - root.intro) * 60 * root.u
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(1, 0.92, 0.95, 0.07 + 0.01 * Math.sin(root.t * 1.5))
                    PathAngleArc { radiusX: moon.r * 2.6; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(1, 0.92, 0.95, 0.07 + 0.01 * Math.sin(root.t * 1.5 + 1))
                    PathAngleArc { radiusX: moon.r * 2.0; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(1, 0.92, 0.95, 0.08 + 0.01 * Math.sin(root.t * 1.5 + 2))
                    PathAngleArc { radiusX: moon.r * 1.6; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(1, 0.92, 0.95, 0.09 + 0.01 * Math.sin(root.t * 1.5 + 3))
                    PathAngleArc { radiusX: moon.r * 1.3; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath {
                    strokeWidth: -1
                    fillGradient: LinearGradient {
                        x1: 0; y1: -moon.r; x2: 0; y2: moon.r
                        GradientStop { position: 0.0; color: "#fffaf2" }
                        GradientStop { position: 1.0; color: "#ffe6ea" }
                    }
                    PathAngleArc { radiusX: moon.r; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(0.95, 0.72, 0.80, 0.22)
                    PathAngleArc { centerX: -0.35 * moon.r; centerY: -0.20 * moon.r; radiusX: 0.28 * moon.r; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(0.95, 0.72, 0.80, 0.22)
                    PathAngleArc { centerX: 0.25 * moon.r; centerY: 0.10 * moon.r; radiusX: 0.20 * moon.r; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(0.95, 0.72, 0.80, 0.22)
                    PathAngleArc { centerX: -0.05 * moon.r; centerY: 0.42 * moon.r; radiusX: 0.16 * moon.r; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeWidth: -1; fillColor: Qt.rgba(0.95, 0.72, 0.80, 0.22)
                    PathAngleArc { centerX: 0.40 * moon.r; centerY: -0.38 * moon.r; radiusX: 0.12 * moon.r; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
            }
        }

        // ── cel-shaded clouds, drifting with the wind ───────────────────────
        Repeater {
            model: [
                { x: 0.12, y: 0.44, s: 1.25, v: 9,  c: [[0,0,1],[1.1,-0.35,1.25],[2.3,-0.1,1.05],[3.2,0.15,0.8],[-0.9,0.2,0.75],[1.6,0.35,0.9]] },
                { x: 0.56, y: 0.57, s: 0.95, v: 14, c: [[0,0,1],[1.0,-0.4,1.2],[2.1,0,0.95],[-0.8,0.2,0.7],[2.9,0.25,0.6]] },
                { x: 0.34, y: 0.25, s: 0.62, v: 6,  c: [[0,0,1],[0.9,-0.3,1.1],[1.9,0.05,0.85],[-0.7,0.15,0.6]] }
            ]
            Item {
                id: cloud
                readonly property var cfg: modelData
                readonly property real unit: 62 * root.u * cfg.s
                readonly property real ox: unit * 1.9
                readonly property real oy: unit * 1.8
                width: Math.ceil(unit * 6.4); height: Math.ceil(unit * 3.6)
                // whole-pixel positions keep the layer texture 1:1 with the screen (no resampling blur)
                x: Math.round(root.wrap(cfg.x * root.width - root.windW * cfg.v * root.u + 400 * root.u, root.width + 800 * root.u) - 400 * root.u - ox)
                y: Math.round(cfg.y * root.height - oy)
                opacity: root.easeOut(root.seg(0.2 + index * 0.15, 1.4 + index * 0.15))
                layer.enabled: true          // fade as one flat shape, not overlapping circles
                Repeater {   // warm underside light
                    model: cloud.cfg.c
                    Rectangle {
                        width: cloud.unit * modelData[2] * 2; height: width; radius: width / 2; antialiasing: true
                        x: cloud.ox + cloud.unit * modelData[0] - width / 2; y: cloud.oy + cloud.unit * modelData[1] - height / 2 + cloud.unit * 0.22
                        color: "#ffc1cf"
                    }
                }
                Repeater {   // body
                    model: cloud.cfg.c
                    Rectangle {
                        width: cloud.unit * modelData[2] * 2; height: width; radius: width / 2; antialiasing: true
                        x: cloud.ox + cloud.unit * modelData[0] - width / 2; y: cloud.oy + cloud.unit * modelData[1] - height / 2
                        color: "#a86aa8"
                    }
                }
                Repeater {   // cool top shade
                    model: cloud.cfg.c
                    Rectangle {
                        width: cloud.unit * modelData[2] * 1.5; height: width; radius: width / 2; antialiasing: true
                        x: cloud.ox + cloud.unit * modelData[0] - width / 2 - cloud.unit * 0.12; y: cloud.oy + cloud.unit * modelData[1] - height / 2 - cloud.unit * 0.28
                        color: "#8a5aa0"
                    }
                }
            }
        }

        // ── distant petals (behind the hills, tinted by the sky) ────────────
        Repeater {
            model: 55
            Petal {
                readonly property real ph: root.t * (1.4 + root.hash(index + 610) * 1.2) + root.hash(index + 611) * 6.28
                size: (5 + root.hash(index + 612) * 3.5) * root.u
                front: "#e9b0d6"; back: "#c98fc4"
                x: root.wrap(root.hash(index + 613) * root.width - root.windW * (26 + root.hash(index + 614) * 22) * root.u + Math.sin(ph) * 10 * root.u, root.width + 40 * root.u) - 20 * root.u
                y: root.wrap(root.hash(index + 615) * root.height * 0.85 + root.t * (16 + root.hash(index + 616) * 14) * root.u, root.height * 0.85) - root.pan * 0.4
                spin: 30 * Math.cos(ph) + index * 41
                tumble: root.t * (90 + root.hash(index + 617) * 140) + index * 57
                opacity: root.easeOut(root.seg(0.4, 1.4)) * 0.55
            }
        }

        // ── hills and torii ─────────────────────────────────────────────────
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            transform: Translate { y: (1 - root.intro) * 50 * root.u }
            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; y1: root.height * 0.70; x2: 0; y2: root.height
                    GradientStop { position: 0.0; color: "#5a3a7e" }
                    GradientStop { position: 1.0; color: "#2a1a4a" }
                }
                PathPolyline { path: root.hillPts(1.3, 0.80, 0.045) }
            }
        }
        Item {
            id: nearHill
            anchors.fill: parent
            transform: Translate { y: (1 - root.intro) * 110 * root.u }
            readonly property var pts: root.hillPts(4.1, 0.86, 0.06)
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(1, 0.68, 0.80, 0.55); strokeWidth: 2 * root.u
                    fillColor: "#160d2c"
                    PathPolyline { path: nearHill.pts }
                }
            }
            Item {
                id: torii
                readonly property int at: 33                         // hill sample index (of 120)
                readonly property real s: 1.35 * root.u
                x: nearHill.pts[at].x; y: nearHill.pts[at].y + 6 * root.u
                function pts2(arr) { return arr.map(function (v) { return Qt.point(v[0] * torii.s, v[1] * torii.s) }) }
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: -1; fillColor: "#120a24"; PathPolyline { path: torii.pts2([[-70, 0], [-52, 0], [-56, -202], [-69, -202], [-70, 0]]) } }
                    ShapePath { strokeWidth: -1; fillColor: "#120a24"; PathPolyline { path: torii.pts2([[52, 0], [70, 0], [69, -202], [56, -202], [52, 0]]) } }
                    ShapePath { strokeWidth: -1; fillColor: "#120a24"; PathPolyline { path: torii.pts2([[-92, -156], [92, -156], [92, -142], [-92, -142], [-92, -156]]) } }
                    ShapePath { strokeWidth: -1; fillColor: "#120a24"; PathPolyline { path: torii.pts2([[-7, -190], [7, -190], [7, -156], [-7, -156], [-7, -190]]) } }
                    ShapePath { strokeWidth: -1; fillColor: "#120a24"; PathPolyline { path: torii.pts2([[-100, -200], [100, -200], [100, -190], [-100, -190], [-100, -200]]) } }
                    ShapePath {   // kasagi with curved, upswept ends
                        strokeWidth: -1; fillColor: "#120a24"
                        startX: -132 * torii.s; startY: -233 * torii.s
                        PathQuad { controlX: 0; controlY: -205 * torii.s; x: 132 * torii.s; y: -233 * torii.s }
                        PathLine { x: 116 * torii.s; y: -208 * torii.s }
                        PathQuad { controlX: 0; controlY: -194 * torii.s; x: -116 * torii.s; y: -208 * torii.s }
                        PathLine { x: -132 * torii.s; y: -233 * torii.s }
                    }
                    ShapePath {   // rim light along the top
                        fillColor: "transparent"; strokeColor: Qt.rgba(1, 0.70, 0.82, 0.75); strokeWidth: 2 * root.u
                        capStyle: ShapePath.RoundCap
                        startX: -132 * torii.s; startY: -233 * torii.s
                        PathQuad { controlX: 0; controlY: -205 * torii.s; x: 132 * torii.s; y: -233 * torii.s }
                    }
                }
            }
        }

        // ── cherry branch from the top-right, swaying ───────────────────────
        Item {
            id: branch
            // anchor at the top-right corner; coordinates below are in u from it
            x: root.width; y: 0
            readonly property real sway: Math.sin(root.t * 0.7) * 0.8 + (root.windNow - 1) * 0.6
            // all branch geometry is in u-units (size-independent), scaled only when drawn,
            // so a resize never rebuilds the Repeaters below (rebuilding Shapes mid-polish can crash Qt)
            function bp(dx, dy) { return Qt.point(dx, dy) }
            readonly property var main: [bp(40, -20), bp(-110, 60), bp(-250, 112), bp(-390, 140), bp(-520, 132), bp(-600, 108)]
            readonly property var twigs: [
                [bp(-110, 60), bp(-150, 150), bp(-175, 235)],
                [bp(-250, 112), bp(-292, 52), bp(-330, 18)],
                [bp(-390, 140), bp(-440, 205), bp(-470, 250)],
                [bp(-30, 28), bp(-12, 110), bp(-26, 180), bp(-52, 245)],
                [bp(-520, 132), bp(-560, 175)]
            ]
            // blossom clusters: [dx, dy, size]
            readonly property var blooms: {
                var b = [], all = [main].concat(twigs), n = 0
                for (var i = 0; i < all.length; ++i) {
                    var line = all[i]
                    for (var j = 1; j < line.length; ++j) {
                        for (var k = 0; k < 4; ++k) {
                            var f = (k + 0.5 + root.hash(++n) * 0.6) / 4.3
                            var px = line[j - 1].x + (line[j].x - line[j - 1].x) * f
                            var py = line[j - 1].y + (line[j].y - line[j - 1].y) * f
                            b.push([px + (root.hash(n + 50) - 0.5) * 30, py + (root.hash(n + 90) - 0.5) * 26, 9 + root.hash(n + 130) * 7])
                        }
                    }
                }
                return b
            }
            opacity: root.easeOut(root.seg(0.3, 1.2))
            transform: Rotation { origin.x: 0; origin.y: 0; angle: branch.sway }

            readonly property var runs: root.strokeRuns(main, 38, 7, 7)
                .concat(root.strokeRuns(twigs[0], 14, 3, 4))
                .concat(root.strokeRuns(twigs[1], 12, 3, 4))
                .concat(root.strokeRuns(twigs[2], 12, 3, 4))
                .concat(root.strokeRuns(twigs[3], 15, 3, 4))
                .concat(root.strokeRuns(twigs[4], 8, 2, 3))
            function scaled(pts) { return pts.map(function (q) { return Qt.point(q.x * root.u, q.y * root.u) }) }
            Repeater {   // rim light pass (slightly wider, under the bark)
                model: branch.runs
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"; strokeColor: Qt.rgba(1, 0.70, 0.82, 0.35)
                        strokeWidth: (modelData[1] + 2.4) * root.u
                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: branch.scaled(modelData[0]) }
                    }
                }
            }
            Repeater {   // bark
                model: branch.runs
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"; strokeColor: "#1b0f28"
                        strokeWidth: modelData[1] * root.u
                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: branch.scaled(modelData[0]) }
                    }
                }
            }
            Repeater {
                model: branch.blooms
                Item {
                    id: bloom
                    readonly property real s: modelData[2] * root.u * 1.15
                    readonly property bool bud: root.hash(index + 900) > 0.82
                    x: modelData[0] * root.u; y: modelData[1] * root.u
                    // each blossom nods in the wind on its own, some seen at an angle
                    rotation: Math.sin(root.t * 2.2 + index * 1.3) * 6 * root.windNow
                    transform: Scale { yScale: 0.62 + 0.38 * root.hash(index + 901); xScale: 1 }
                    Shape {
                        visible: !bloom.bud
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {   // soft shadow under the flower
                            strokeWidth: -1; fillColor: Qt.rgba(0.55, 0.20, 0.42, 0.55)
                            fillRule: ShapePath.WindingFill
                            PathSvg { path: root.flowerPath(bloom.s * 1.04, root.hash(index + 902) * 6.28 + 0.1) }
                        }
                        ShapePath {
                            strokeColor: Qt.rgba(0.85, 0.40, 0.60, 0.6); strokeWidth: 0.8 * root.u
                            fillRule: ShapePath.WindingFill
                            fillGradient: RadialGradient {
                                centerX: 0; centerY: 0; focalX: 0; focalY: 0; centerRadius: bloom.s
                                GradientStop { position: 0.0; color: "#ff7fa8" }
                                GradientStop { position: 0.35; color: "#ffb6cd" }
                                GradientStop { position: 1.0; color: "#fff0f5" }
                            }
                            PathSvg { path: root.flowerPath(bloom.s, root.hash(index + 902) * 6.28) }
                        }
                    }
                    Repeater {   // stamens
                        model: bloom.bud ? 0 : 7
                        Rectangle {
                            readonly property real a: index * 2 * Math.PI / 7 + 0.3
                            width: 2.4 * root.u; height: width; radius: width / 2; antialiasing: true
                            x: Math.cos(a) * bloom.s * 0.30 - width / 2; y: Math.sin(a) * bloom.s * 0.30 - height / 2
                            color: "#ffe58a"
                        }
                    }
                    Rectangle {   // centre / bud
                        width: bloom.bud ? bloom.s * 0.9 : bloom.s * 0.26; height: width; radius: width / 2; antialiasing: true
                        x: -width / 2; y: -height / 2
                        color: bloom.bud ? "#f2789f" : "#c2185b"
                        border.color: bloom.bud ? "#ffc1d4" : "transparent"; border.width: bloom.bud ? 1.2 * root.u : 0
                    }
                }
            }
        }

        // ── lantern string, tied to the branch = progress ───────────────────
        Item {
            id: lanterns
            anchors.fill: parent
            readonly property int n: 11
            readonly property point a: Qt.point(-0.02 * root.width, root.height * 0.07)
            readonly property point b: Qt.point(root.width - 300 * root.u, 128 * root.u)
            readonly property real sag: root.height * 0.075
            function at(s) { return Qt.point(a.x + (b.x - a.x) * s, a.y + (b.y - a.y) * s + sag * 4 * s * (1 - s)) }
            readonly property real draw: root.easeInOut(root.seg(0.6, 1.6))
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"; strokeColor: "#1c0f2e"; strokeWidth: 2.4 * root.u
                    PathPolyline {
                        path: {
                            var p = []
                            for (var i = 0; i <= 48; ++i) p.push(lanterns.at(i / 48 * lanterns.draw))
                            return p
                        }
                    }
                }
            }
            Repeater {
                model: lanterns.n
                Item {
                    id: lan
                    readonly property point pos: lanterns.at((index + 0.6) / (lanterns.n + 0.2))
                    readonly property real lit: root.clamp(root.progress * lanterns.n * 1.02 - index, 0, 1)
                    readonly property real flick: lit > 0 && lit < 1 ? (root.hash(Math.floor(root.t * 30) + index) > 0.4 ? 1 : 0.3) : 1
                    readonly property real glow: lit * flick * (0.92 + 0.08 * Math.sin(root.t * 7 + index * 1.7))
                    readonly property real hang: root.easeOutBack(root.clamp((root.t - 0.9 - index * 0.06) / 0.5, 0, 1))
                    x: pos.x; y: pos.y
                    rotation: Math.sin(root.t * 1.4 + index * 0.8) * 3 * root.windNow
                    scale: hang * 1.22
                    Shape {   // soft glow
                        y: 26 * root.u
                        preferredRendererType: Shape.CurveRenderer
                        visible: lan.glow > 0.01
                        ShapePath {
                            strokeWidth: -1
                            fillGradient: RadialGradient {
                                centerX: 0; centerY: 0; focalX: 0; focalY: 0; centerRadius: 70 * root.u
                                GradientStop { position: 0.0; color: Qt.rgba(1, 0.78, 0.45, 0.50 * lan.glow) }
                                GradientStop { position: 0.35; color: Qt.rgba(1, 0.62, 0.35, 0.20 * lan.glow) }
                                GradientStop { position: 1.0; color: Qt.rgba(1, 0.55, 0.35, 0.0) }
                            }
                            PathAngleArc { radiusX: 70 * root.u; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
                        }
                    }
                    Rectangle { x: -width / 2; width: 2 * root.u; height: 8 * root.u; color: "#1c0f2e" }
                    Rectangle {
                        width: 30 * root.u; height: 38 * root.u; radius: 13 * root.u; antialiasing: true
                        x: -width / 2; y: 7 * root.u
                        border.color: "#1c0f2e"; border.width: 2.5 * root.u
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.tint("#5a2f4f", Qt.rgba(1, 0.55, 0.25, lan.glow)) }
                            GradientStop { position: 0.5; color: Qt.tint("#6e3a5e", Qt.rgba(1, 0.93, 0.70, lan.glow)) }
                            GradientStop { position: 1.0; color: Qt.tint("#5a2f4f", Qt.rgba(1, 0.55, 0.25, lan.glow)) }
                        }
                        Repeater {
                            model: 2
                            Rectangle { x: 0; width: parent.width; height: 1.5 * root.u; y: parent.height * (0.35 + index * 0.3); color: Qt.rgba(0.11, 0.06, 0.18, 0.45) }
                        }
                    }
                    Rectangle { width: 18 * root.u; height: 5 * root.u; x: -width / 2; y: 5 * root.u; color: "#1c0f2e"; radius: 1.5 * root.u; antialiasing: true }
                    Rectangle { width: 18 * root.u; height: 5 * root.u; x: -width / 2; y: 42 * root.u; color: "#1c0f2e"; radius: 1.5 * root.u; antialiasing: true }
                    Rectangle {
                        width: 3 * root.u; height: 12 * root.u; x: -width / 2; y: 47 * root.u
                        color: Qt.tint("#7a2f45", Qt.rgba(1, 0.4, 0.4, lan.glow * 0.6))
                    }
                }
            }
        }

        // ── petals shed by the branch: let go, accelerate, catch the wind ───
        Repeater {
            model: 14
            Petal {
                readonly property var bloom: branch.blooms[(index * 7) % branch.blooms.length]
                readonly property real period: 3.6 + root.hash(index + 700) * 2.0
                readonly property real q: root.wrap(root.t - root.hash(index + 701) * period, period)
                readonly property real fall: 95 * root.u * (q - (1 - Math.exp(-2.2 * q)) / 2.2)
                readonly property real ph: q * 3.4 + index
                size: (13 + root.hash(index + 702) * 6) * root.u
                x: branch.x + bloom[0] * root.u - fall * 1.25 * (0.6 + 0.4 * root.windNow) + Math.sin(ph) * 22 * root.u * Math.min(1, q)
                y: branch.y + bloom[1] * root.u + fall - 8 * root.u * Math.cos(2 * ph) * Math.min(1, q)
                spin: 35 * Math.cos(ph) + index * 50
                tumble: q * (160 + root.hash(index + 703) * 120)
                opacity: root.easeOut(root.seg(0.8, 1.3)) * root.clamp(q * 4, 0, 1) * root.clamp((period - q) * 2, 0, 1)
            }
        }

        // ── mid-air petals: zig-zag fall, 3-D tumble ────────────────────────
        Repeater {
            model: 62
            Petal {
                readonly property real depth: 0.7 + root.hash(index + 200) * 0.7
                readonly property real ph: root.t * (1.2 + root.hash(index + 210) * 1.4) + root.hash(index + 211) * 6.28
                readonly property real amp: (14 + root.hash(index + 212) * 26) * root.u * depth
                size: (11 + root.hash(index + 213) * 9) * root.u * depth
                front: root.hash(index + 207) > 0.35 ? "#ffc9da" : "#ffb3cc"
                back: "#ee8db0"
                axisX: 0.6 + root.hash(index + 214) * 0.4
                axisY: root.hash(index + 215) - 0.3
                x: root.wrap(root.hash(index + 203) * root.width - root.windW * (40 + root.hash(index + 201) * 45) * root.u * depth + Math.sin(ph) * amp,
                             root.width + 80 * root.u) - 40 * root.u
                // leaves slow at the ends of each swing and drop through the middle
                y: root.wrap(root.hash(index + 204) * root.height + root.t * (34 + root.hash(index + 202) * 30) * root.u * depth - Math.cos(2 * ph) * amp * 0.28,
                             root.height + 80 * root.u) - 40 * root.u - root.pan
                spin: 38 * Math.cos(ph) + index * 37
                tumble: root.t * (110 + root.hash(index + 205) * 160) + index * 23
                opacity: root.easeOut(root.seg(0.3, 1.2)) * (0.75 + 0.25 * (depth - 0.7) / 0.7)
            }
        }

        // ── greeting ────────────────────────────────────────────────────────
        Column {
            id: greet
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height * 0.835 - root.pan
            spacing: 4 * root.u
            readonly property real e: root.easeOutExpo(root.seg(1.2, 2.3))
            opacity: e
            transform: Translate { y: (1 - greet.e) * 20 * root.u }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "おかえりなさい"
                color: "#ffd6e3"
                renderType: Text.CurveRendering
                font.family: "Noto Sans CJK JP"; font.weight: Font.Medium
                font.pixelSize: 22 * root.u; font.letterSpacing: 10 * root.u
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "xar11to"
                color: "#ffffff"
                renderType: Text.CurveRendering
                font.family: "Inter"; font.weight: Font.Light
                font.pixelSize: 46 * root.u; font.letterSpacing: 4 * root.u
            }
        }

        // ── close-up petals, out of focus, drifting past the lens ───────────
        Repeater {
            model: 6
            Petal {
                readonly property real ph: root.t * (0.6 + root.hash(index + 800) * 0.4) + index * 1.9
                soft: true
                size: (70 + root.hash(index + 801) * 50) * root.u
                front: "#ffc2d6"; back: "#f7a3c0"
                x: root.wrap(root.hash(index + 802) * root.width - root.windW * (90 + root.hash(index + 803) * 50) * root.u + Math.sin(ph) * 40 * root.u,
                             root.width + 300 * root.u) - 150 * root.u
                y: root.wrap(root.hash(index + 804) * root.height + root.t * (55 + root.hash(index + 805) * 30) * root.u,
                             root.height + 300 * root.u) - 150 * root.u - root.pan
                spin: 25 * Math.cos(ph) + index * 60
                tumble: root.t * (40 + root.hash(index + 806) * 50) + index * 70
                opacity: root.easeOut(root.seg(0.6, 1.6)) * 0.45
            }
        }
    }

    // fine film grain: breaks up 8-bit banding in the big sky gradients.
    // A shipped 128px noise tile (generating it with Canvas at runtime races Qt's polish pass).
    Image {
        anchors.fill: parent
        source: "grain.png"
        fillMode: Image.Tile
        smooth: false
        opacity: 0.035
    }

    // ── exit: petal storm on the wind, then night ───────────────────────────
    Repeater {
        model: 240
        Petal {
            readonly property real q: root.outroStart < 0 ? -1 : root.t - root.outroStart - root.hash(index + 500) * 0.15
            readonly property real depth: 0.8 + root.hash(index + 501) * 1.6
            visible: q > 0
            size: 22 * root.u * depth
            front: index % 3 ? "#ffc4d7" : "#ffd9e5"
            back: "#f093b5"
            x: root.width + 100 * root.u + root.hash(index + 504) * root.width * 0.9 - q * root.width * (2.0 + root.hash(index + 502) * 0.9)
            y: root.hash(index + 503) * root.height + Math.sin(q * 6 + index) * 40 * root.u + q * 120 * root.u
            spin: q * 300 + index * 31
            tumble: q * 500 + index * 47
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "#ffe3ec"
        opacity: 0.32 * Math.sin(Math.PI * root.clamp((root.outro - 0.25) / 0.45, 0, 1))
    }
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.easeInOut(root.clamp((root.outro - 0.5) / 0.5, 0, 1))
    }
}
