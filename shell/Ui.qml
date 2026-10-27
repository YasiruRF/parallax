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
    property string ccPage: "main"     // main, wifi, bt, sound
    property string launcher: ""       // "", spotlight, launchpad
    property string searchSeed: ""     // text typed in the overview, handed to Spotlight
    property bool mc: false            // Mission Control
    property bool splash: true         // the start-up splash (Splash.qml) is on screen; it clears this, or decides to skip
    Timer { running: ui.splash; interval: 12000; onTriggered: ui.splash = false }   // never hold the desktop behind a broken splash

    property bool dnd: false
    property bool focusMode: false
    property bool lowPower: false
    property bool genie: true
    property bool shake: true
    property real brightness: 0.72
    property var todos: []             // [{ t: "text", done: false }]

    readonly property string dataDir: Quickshell.env("HOME") + "/.local/share/parallax"

    function openPop(name, screenName) {
        if (pop === name && popScreen === screenName) { pop = ""; return }
        ccPage = "main"
        popScreen = screenName || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")
        pop = name
    }
    function closeAll() { pop = ""; launcher = ""; mc = false }

    // ---------- windows ----------
    // A window's app id comes from its Wayland handle (lastIpcObject is empty unless refreshed, so it is not used here).
    function appId(t) { return t && t.wayland ? String(t.wayland.appId).toLowerCase() : "" }
    function hidden(t) { return !!t.workspace && String(t.workspace.name).indexOf("special:") === 0 }
    function minimized(t) { return !!t.workspace && String(t.workspace.name).indexOf("special:minimized") === 0 }
    function bare(t) { return String(t.address).replace(/^0x/, "") }
    // bring a window forward: un-minimise (genie back out), un-park (Show desktop), or just focus it
    function focusWindow(t) {
        if (!t) return
        if (minimized(t)) { plugin(["restore", t.address]); return }
        if (hidden(t)) {
            const ws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
            hypr('hl.dsp.window.move({ workspace = ' + ws + ', follow = false, window = "address:0x' + bare(t) + '" })')
        }
        hypr('hl.dsp.focus({ window = "address:0x' + bare(t) + '" })')
    }
    function minimizeWindow(t) { if (t) plugin(["minimize", t.address]) }

    // focus history, most recent first, for Alt+Tab
    property var mru: []
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const t = Hyprland.activeToplevel
            if (!t || !t.address) return
            ui.mru = [String(t.address)].concat(ui.mru.filter(a => a !== String(t.address))).slice(0, 64)
        }
    }
    // every real window, in focus-history order (never-focused ones last)
    function windowsByRecent() {
        const all = Hyprland.toplevels.values.filter(t => !!t.wayland)
        const rank = a => { const i = mru.indexOf(String(a)); return i < 0 ? 1e6 : i }
        return all.slice().sort((a, b) => rank(a.address) - rank(b.address))
    }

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
            const code = 'hl.monitor({ output = "' + m.name + '", mode = "preferred", position = "auto", scale = 1.25, mirror = "' + (on ? src : "") + '" })'
            Quickshell.execDetached(["hyprctl", "eval", code])
        })
    }

    // Hyprland 0.56 is configured in Lua, so dispatchers are Lua expressions
    function hypr(expr) { Hyprland.dispatch(expr) }
    function gotoWorkspace(i) { hypr("hl.dsp.focus({ workspace = " + i + " })") }
    function exec(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    // start an app: the pointer spins (plugin "busy") until its first window opens, so a slow start is visible
    function launch(cmd) { plugin(["busy", "on"]); exec(cmd) }
    function launchEntry(e) { if (!e) return; plugin(["busy", "on"]); e.execute() }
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
