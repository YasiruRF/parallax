import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The start-up splash: assets/splash/parallax-splash.html, frame for frame, once per login.
// One clock `t` (seconds) drives everything; each layer is a pure function of t with the page's own cubic-bezier curves,
// so the timing matches the CSS keyframes exactly. Hand-off as in preview/index.html (#boot): progress completes at 4.5s,
// the lockup exits at 5.0s (.7s), then the overlay fades over --t-slow while the desktop's entrance (dock) starts.
// Click or Escape skips to the exit. The artwork layers come from tools/gen-splash.py.
Scope {
    id: sp

    property real t: 0
    readonly property real tReady: 4.5
    readonly property real tDone: 5.0          // ready + 500ms: .done (lockup exit, .7s)
    readonly property real tOut: 5.7           // exit finished: parent.postMessage('parallax:done') -> #boot.out
    readonly property real tEnd: 6.3           // overlay faded (--t-slow)
    property bool playing: false

    NumberAnimation { id: clock; target: sp; property: "t"; from: 0; to: sp.tEnd; duration: sp.tEnd * 1000
        onFinished: { sp.playing = false } }
    onTChanged: if (t >= tOut && Ui.splash) Ui.splash = false

    function skip() { if (playing && t < tDone) { clock.stop(); clock.from = tDone; clock.duration = (tEnd - tDone) * 1000; clock.start() } }

    // once per login: the marker is named after this Hyprland instance, so a restarted shell does not replay it but the
    // next login does (the runtime dir outlives a logout while the user's services keep running)
    Process {
        running: true
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/parallax-splash-${HYPRLAND_INSTANCE_SIGNATURE:-x}\"; if [ -e \"$f\" ] || [ -n \"$PARALLAX_NO_SPLASH\" ]; then echo skip; else touch \"$f\"; echo play; fi"]
        stdout: StdioCollector { onStreamFinished: { if (text.trim() === "play") sp.start(); else Ui.splash = false } }
    }
    function start() { Ui.splash = true; playing = true; clock.from = 0; clock.duration = tEnd * 1000; clock.restart() }
    // the screenshot harness (tools/qml-shot.sh) shows a settled frame
    Connections { target: Ui; function onSplashChanged() { if (Ui.splash && !sp.playing) { sp.playing = true; clock.stop(); sp.t = 3.6 } } }

    // one plane of the mark: slides in from (dx, dy), fades and un-blurs as `ap` goes 0 -> 1
    component Piece: Item {
        id: pc
        property string src
        property real mv: 1
        property real ap: 1
        property real dx: 0
        property real dy: 0
        opacity: ap
        transform: Translate { x: pc.dx * (1 - pc.mv); y: pc.dy * (1 - pc.mv) }
        Image { id: pimg; anchors.fill: parent; source: pc.src; sourceSize: Qt.size(pc.width * 2, pc.height * 2); smooth: true; visible: pc.ap >= 1 }
        MultiEffect { anchors.fill: parent; source: pimg; visible: pc.ap < 1; blurEnabled: true; blurMax: 8; blur: (1 - pc.ap) * 4 / 8 }
    }

    // CSS cubic-bezier(x1, y1, x2, y2) evaluated at progress x
    function cb(x1, y1, x2, y2, x) {
        if (x <= 0) return 0
        if (x >= 1) return 1
        let u = x
        for (let i = 0; i < 8; i++) {
            const bx = 3 * x1 * u * (1 - u) * (1 - u) + 3 * x2 * u * u * (1 - u) + u * u * u - x
            const d = 3 * x1 * (1 - u) * (1 - u) + 6 * (x2 - x1) * u * (1 - u) + 3 * (1 - x2) * u * u
            if (Math.abs(bx) < 1e-5 || d === 0) break
            u = Math.max(0, Math.min(1, u - bx / d))
        }
        return 3 * y1 * u * (1 - u) * (1 - u) + 3 * y2 * u * u * (1 - u) + u * u * u
    }
    // progress of an animation (delay, duration) at the current time, eased; animation-fill-mode: both
    function at(delay, dur, x1, y1, x2, y2) { return cb(x1, y1, x2, y2, Math.max(0, Math.min(1, (t - delay) / dur))) }
    function seg(delay, dur, from, to, x1, y1, x2, y2) { return cb(x1, y1, x2, y2, Math.max(0, Math.min(1, ((t - delay) / dur - from) / (to - from)))) }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            // up from the shell's very first frame (Ui.splash starts true), not only once the play/skip check has answered:
            // otherwise the wallpaper showed for a moment between the login screen and the splash
            visible: Ui.splash || sp.playing
            WlrLayershell.namespace: "parallax-splash"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: sp.playing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            readonly property real ww: width
            readonly property real wh: height
            // pointer parallax (-0.5 .. 0.5)
            property real mx: 0
            property real my: 0

            Item {
                id: stage
                anchors.fill: parent
                opacity: 1 - sp.at(sp.tOut, 0.6, 0.4, 0, 0.2, 1)      // #boot.out: opacity over --t-slow on --ease-io
                focus: true
                Keys.onPressed: e => { if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Space) sp.skip() }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: sp.skip()
                    onPositionChanged: m => { win.mx = m.x / win.ww - 0.5; win.my = m.y / win.wh - 0.5 } }

                // solid ink under the gradient: the Canvas paints a frame late, and the first frame must already cover the desktop
                Rectangle { anchors.fill: parent; color: Theme.ink }
                // .stage background: radial-gradient(ellipse 60% 55% at 50% 46%, #141012 0%, #0B0B0C 70%), painted once
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d"), w = width, h = height
                        c.fillStyle = "#0B0B0C"; c.fillRect(0, 0, w, h)
                        c.save(); c.translate(w * 0.5, h * 0.46); c.scale(1, (h * 0.55) / (w * 0.6))
                        const g = c.createRadialGradient(0, 0, 0, 0, 0, w * 0.6)
                        g.addColorStop(0, "#141012"); g.addColorStop(0.7, "#0B0B0C"); g.addColorStop(1, "#0B0B0C")
                        c.fillStyle = g; c.fillRect(-w, -h * 2, w * 2, h * 4); c.restore()
                    }
                }

                // #depth: three planes of slanted streaks drifting along the mark's 49.6 degree stroke
                Item {
                    id: depth
                    anchors.fill: parent
                    property var st: []
                    readonly property int n: Math.round(Math.min(70, (win.ww * win.wh) / 16000))
                    function spawn(anywhere) {
                        const z = [0.25, 0.55, 1][Math.floor(Math.random() * 3)]
                        return { z: z, x: Math.random() * (win.ww + 400) - 200, y: anywhere ? Math.random() * (win.wh + 400) - 200 : -200 - Math.random() * 200,
                                 len: (40 + Math.random() * 140) * z, v: (0.25 + Math.random() * 0.6) * z, red: Math.random() < 0.18 * z }
                    }
                    Component.onCompleted: { const a = []; for (let i = 0; i < n; i++) a.push(spawn(true)); st = a }
                    Repeater {
                        id: streaks
                        model: depth.st.length
                        Rectangle {
                            id: sr
                            required property int index
                            readonly property var s: depth.st[index]
                            readonly property color c: s.red ? Qt.rgba(200 / 255, 7 / 255, 45 / 255, 0.32 * s.z) : Qt.rgba(212 / 255, 212 / 255, 212 / 255, 0.32 * s.z)
                            width: s.len; height: s.z * 1.4
                            transformOrigin: Item.Left
                            rotation: -49.46
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: sr.c }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                    }
                    FrameAnimation {
                        running: sp.playing
                        onTriggered: {
                            const k = Math.min(frameTime, 0.05) * 60       // the page moves streaks per 60fps frame
                            for (let i = 0; i < depth.st.length; i++) {
                                const s = depth.st[i]
                                s.x += -0.65 * s.v * k; s.y += 0.76 * s.v * k
                                if (s.y - s.len > win.wh + 50 || s.x + s.len < -50) { Object.assign(s, depth.spawn(false)); s.x = Math.random() * (win.ww + 600) }
                                const it = streaks.itemAt(i)
                                if (!it) continue
                                it.x = s.x + win.mx * 24 * s.z
                                it.y = s.y + win.my * 16 * s.z - it.height / 2
                            }
                        }
                    }
                }

                // .grain: noise at 7%, jittering in 6 steps per 1.2s
                Item {
                    anchors.fill: parent; clip: true; opacity: 0.07
                    Image {
                        readonly property int step: Math.floor((sp.t % 1.2) / 0.2)
                        readonly property var kf: [[0, 0], [-0.03, 0.02], [0.02, -0.03], [-0.02, -0.01], [0.03, 0.01], [0, 0]]
                        x: -win.ww * 0.5 + kf[step][0] * win.ww * 2; y: -win.wh * 0.5 + kf[step][1] * win.wh * 2
                        width: win.ww * 2; height: win.wh * 2
                        source: "img/splash/grain.png"; fillMode: Image.Tile; smooth: false
                    }
                }

                // .lockup: min(560px, 82vw), mark (46%) / wordmark / status rail, gap clamp(28px, 5vh, 48px)
                Item {
                    id: lockup
                    readonly property real lw: Math.min(560, win.ww * 0.82)
                    readonly property real gap: Math.max(28, Math.min(win.wh * 0.05, 48))
                    readonly property real markW: lw * 0.46
                    readonly property real markH: markW * 152 / 220
                    readonly property real s: markW / 220            // px per mark viewBox unit
                    readonly property real ws: lw / 461              // px per wordmark viewBox unit
                    readonly property real wordH: lw * 30 / 461
                    readonly property real railH: 2 + 10 + 14
                    width: lw; height: markH + gap + wordH + gap + railH
                    x: (win.ww - width) / 2; y: (win.wh - height) / 2
                    // .stage.done .lockup: exit .7s cubic-bezier(.7,0,.84,0)
                    readonly property real ex: sp.at(sp.tDone, 0.7, 0.7, 0, 0.84, 0)
                    opacity: 1 - ex
                    transform: [ Scale { origin.x: lockup.width / 2; origin.y: lockup.height / 2; xScale: 1 - 0.02 * lockup.ex; yScale: xScale },
                                 Translate { x: -40 * lockup.ex; y: 46 * lockup.ex } ]
                    layer.enabled: lockup.ex > 0
                    layer.effect: MultiEffect { blurEnabled: true; blurMax: 16; blur: lockup.ex * 3 / 16 }

                    // .mark-wrap: floats on its own plane against the pointer (transition .4s ease-out)
                    Item {
                        id: mark
                        x: (lockup.width - lockup.markW) / 2 + px; y: py
                        width: lockup.markW; height: lockup.markH
                        property real px: -win.mx * 14
                        property real py: -win.my * 10
                        Behavior on px { NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1] } }
                        Behavior on py { NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1] } }

                        // hook and stem arrive on different planes: 1.1s cubic-bezier(.16,.84,.24,1) after .25s / .4s;
                        // opacity and the 4px blur resolve over the first 60% of the move
                        Piece { src: "img/splash/hook.svg"; width: mark.width; height: mark.height
                            mv: sp.at(0.25, 1.1, 0.16, 0.84, 0.24, 1); ap: sp.seg(0.25, 1.1, 0, 0.6, 0.16, 0.84, 0.24, 1); dx: 70 * lockup.s; dy: -82 * lockup.s
                            // .streak: scaleX from the right end, .7s ease-out after 1.2s
                            Repeater {
                                model: [{ f: "img/splash/streak0.svg", r: 773 }, { f: "img/splash/streak1.svg", r: 822 }]
                                Image {
                                    required property var modelData
                                    readonly property real p: sp.at(1.2, 0.7, 0, 0, 0.58, 1)
                                    anchors.fill: parent; source: modelData.f; sourceSize: Qt.size(width * 2, height * 2); smooth: true
                                    opacity: p
                                    transform: Scale { origin.x: (modelData.r - 726) * lockup.s; xScale: Math.max(0.0001, p) }
                                }
                            }
                        }
                        Piece { src: "img/splash/stem.svg"; width: mark.width; height: mark.height
                            mv: sp.at(0.4, 1.1, 0.16, 0.84, 0.24, 1); ap: sp.seg(0.4, 1.1, 0, 0.6, 0.16, 0.84, 0.24, 1); dx: -70 * lockup.s; dy: 82 * lockup.s }

                        // .sheen: a light band sweeps across the locked mark (1.1s cubic-bezier(.5,0,.3,1) after 1.55s), clipped to its shape
                        Item {
                            id: sheenSrc
                            anchors.fill: parent; visible: false; layer.enabled: sp.t > 1.5 && sp.t < 2.7
                            Image {
                                readonly property real p: sp.at(1.55, 1.1, 0.5, 0, 0.3, 1)
                                x: (567 - 726 + (-60 + 460 * p)) * lockup.s; y: (330 - 344) * lockup.s
                                width: 185 * lockup.s; height: 180 * lockup.s
                                source: "img/splash/sheen.svg"; sourceSize: Qt.size(width, height); smooth: true
                            }
                        }
                        Image { id: sheenMask; anchors.fill: parent; source: "img/splash/mask.svg"; sourceSize: Qt.size(width, height); visible: false; layer.enabled: true }
                        MultiEffect { anchors.fill: parent; visible: sp.t > 1.5 && sp.t < 2.7; source: sheenSrc; maskEnabled: true; maskSource: sheenMask }
                    }

                    // wordmark: letters resolve left to right (.6s cubic-bezier(.2,.7,.2,1), 70ms apart from 1.5s), 14 units of travel
                    Item {
                        y: lockup.markH + lockup.gap
                        width: lockup.lw; height: lockup.wordH
                        Repeater {
                            model: 8
                            Image {
                                required property int index
                                readonly property real p: sp.at(1.5 + index * 0.07, 0.6, 0.2, 0.7, 0.2, 1)
                                anchors.fill: parent
                                source: "img/splash/l" + index + ".svg"; sourceSize: Qt.size(width * 2, height * 2); smooth: true
                                opacity: p
                                transform: Translate { x: 14 * lockup.ws * (1 - p) }
                            }
                        }
                    }

                    // .rail: fades in at 1.9s; progress runs 1.9s -> 4.5s, eased 1 - (1 - t)^2.4
                    Column {
                        y: lockup.markH + lockup.gap + lockup.wordH + lockup.gap
                        width: lockup.lw; spacing: 10
                        opacity: sp.at(1.9, 0.6, 0.25, 0.1, 0.25, 1)
                        readonly property real lin: Math.max(0, Math.min(1, (sp.t - 1.9) / 2.6))
                        readonly property real p: 1 - Math.pow(1 - lin, 2.4)
                        readonly property var steps: ["Initialising", "Calibrating sensors", "Syncing telemetry", "Arming systems", "Systems online"]
                        Item {
                            width: parent.width; height: 2
                            Rectangle { anchors.fill: parent; color: Qt.rgba(212 / 255, 212 / 255, 212 / 255, 0.10) }
                            // glow: box-shadow 0 0 12px crimson, as two soft bands
                            Rectangle { y: -5; height: 12; width: parent.width * parent.parent.p; radius: 6; color: Qt.rgba(200 / 255, 7 / 255, 45 / 255, 0.05) }
                            Rectangle { y: -2; height: 6; width: parent.width * parent.parent.p; radius: 3; color: Qt.rgba(200 / 255, 7 / 255, 45 / 255, 0.10) }
                            Rectangle {
                                height: 2; width: parent.width * parent.parent.p
                                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#650A1A" } GradientStop { position: 1; color: "#C8072D" } }
                            }
                        }
                        Item {
                            width: parent.width; height: 14
                            Text { text: parent.parent.steps[Math.min(4, Math.floor(parent.parent.p * 4 + 0.0001))]; color: "#6B6466"
                                font.family: Theme.fontMono; font.pixelSize: 11; font.letterSpacing: 11 * 0.28; font.capitalization: Font.AllUppercase }
                            Text { anchors.right: parent.right; text: Math.round(parent.parent.p * 100) + "%"; color: "#D4D4D4"
                                font.family: Theme.fontMono; font.pixelSize: 11; font.weight: Font.Medium; font.variableAxes: ({ "wght": Font.Medium }); font.letterSpacing: 11 * 0.28; font.features: { "tnum": 1 } }
                        }
                    }
                }
            }
        }
    }
}
