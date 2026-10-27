pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Shared UI state: which popover is open, toggles, to-dos. One instance for the whole shell.
Singleton {
    id: ui

    property string pop: ""            // "", logo, cc, nc, todo, bat
    property string popScreen: ""
    property real popAnchor: 0         // x centre of the trigger, for the scale origin
    property string ccPage: "main"     // main, wifi, bt, sound
    property string launcher: ""       // "", spotlight, launchpad
    property bool mc: false            // Mission Control

    property bool dnd: false
    property bool focusMode: false
    property bool lowPower: false
    property bool genie: true
    property bool shake: true
    property real brightness: 0.72
    property var todos: []             // [{ t: "text", done: false }]

    readonly property string dataDir: Quickshell.env("HOME") + "/.local/share/parallax"

    function openPop(name, screenName, x) {
        if (pop === name) { pop = ""; return }
        ccPage = "main"
        popScreen = screenName
        popAnchor = x
        pop = name
    }
    function closeAll() { pop = ""; launcher = ""; }

    // screen mirroring: the focused display is mirrored onto every other connected display
    readonly property var monitors: Hyprland.monitors.values
    readonly property bool canMirror: monitors.length > 1
    readonly property bool mirroring: monitors.some(m => { const v = m.lastIpcObject.mirrorOf; return v !== undefined && v !== null && v !== "none" && v !== "" })
    function toggleMirror() {
        if (!canMirror) return
        const src = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : monitors[0].name
        const on = !mirroring
        monitors.forEach(m => {
            if (m.name === src) return
            // on: mirror the source onto this display; off: an empty mirror returns it to the extended layout
            const code = 'hl.monitor({ output = "' + m.name + '", mode = "preferred", position = "auto", scale = "auto", mirror = "' + (on ? src : "") + '" })'
            Quickshell.execDetached(["hyprctl", "eval", code])
        })
    }

    // Hyprland 0.56 is configured in Lua, so dispatchers are Lua expressions
    function hypr(expr) { Hyprland.dispatch(expr) }
    function gotoWorkspace(i) { hypr("hl.dsp.focus({ workspace = " + i + " })") }
    function exec(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    // the plugin owns genie and shake-to-find; it is told through its own hyprctl command
    function plugin(args) { Quickshell.execDetached(["hyprctl", "parallax"].concat(args.map(a => String(a)))) }

    onGenieChanged: plugin(["genie", genie ? "on" : "off"])
    onShakeChanged: plugin(["shake", shake ? "on" : "off"])

    onBrightnessChanged: brightProc.setTo(Math.round(brightness * 100))
    Process {
        id: brightProc
        property bool ready: false
        function setTo(p) { if (ready) { command = ["brightnessctl", "-q", "set", p + "%"]; running = true } }
    }
    Process {
        command: ["brightnessctl", "-m"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")
                if (f.length > 3) ui.brightness = parseInt(f[3]) / 100
                brightProc.ready = true
            }
        }
    }

    // to-dos persist as JSON next to the other parallax data
    FileView {
        id: todoFile
        path: ui.dataDir + "/todo.json"
        printErrors: false
        onLoaded: { try { ui.todos = JSON.parse(text()) } catch (e) { ui.todos = [] } }
        onLoadFailed: ui.todos = []
    }
    function saveTodos() { todoFile.setText(JSON.stringify(todos)) }
    function addTodo(t) { todos = [{ t: t, done: false }].concat(todos); saveTodos() }
    function toggleTodo(i) { const a = todos.slice(); a[i] = { t: a[i].t, done: !a[i].done }; todos = a; saveTodos() }
    function removeTodo(i) { const a = todos.slice(); a.splice(i, 1); todos = a; saveTodos() }
    function clearDone() { todos = todos.filter(x => !x.done); saveTodos() }
}
