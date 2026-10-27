//@ pragma UseQApplication
//@ pragma IconTheme Parallax
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// parallax shell: wallpaper, bar (+ its popovers), dock, launcher, Mission Control, Alt+Tab switcher, notifications. One process.
ShellRoot {
    Wallpaper {}
    MissionControl {}   // before Bar and Dock: same layer, created first, so it stays underneath them
    Bar {}
    Dock {}
    Launcher {}
    Switcher {}
    Toast {}
    Splash {}           // last: above everything while it plays

    // keys bound in hypr/hyprland.lua (Ubuntu layout); global shortcuts reach the shell without starting a process
    function focusedScreen() { return Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "" }
    // Start fires from a key-release bind, which arrives as "released"; the guard stops a press+release pair toggling twice
    property real startAt: 0
    function start() { const n = Date.now(); if (n - startAt < 150) return; startAt = n; Ui.pop = ""; Ui.mc = false; Ui.launcher = Ui.launcher === "launchpad" ? "" : "launchpad" }
    GlobalShortcut { name: "start";         onPressed: start(); onReleased: start() }
    GlobalShortcut { name: "spotlight";     onPressed: Ui.launcher = Ui.launcher === "spotlight" ? "" : "spotlight" }
    // the overview opens when Super is released alone (a release bind), so it listens to both edges with the same guard
    property real tvAt: 0
    function taskview() { const n = Date.now(); if (n - tvAt < 150) return; tvAt = n; Ui.launcher = ""; Ui.pop = ""; Ui.mc = !Ui.mc }
    GlobalShortcut { name: "taskview";      onPressed: taskview(); onReleased: taskview() }
    GlobalShortcut { name: "quicksettings"; onPressed: Ui.openPop("cc", focusedScreen()) }
    GlobalShortcut { name: "notifications"; onPressed: Ui.openPop("nc", focusedScreen()) }
    GlobalShortcut { name: "power";         onPressed: Ui.openPop("logo", focusedScreen()) }

    // the same actions over IPC, for scripts: qs -c parallax ipc call launcher spotlight
    IpcHandler {
        target: "launcher"
        function spotlight(): void { Ui.launcher = Ui.launcher === "spotlight" ? "" : "spotlight" }
        function launchpad(): void { Ui.launcher = Ui.launcher === "launchpad" ? "" : "launchpad" }
    }
    IpcHandler {
        target: "mc"
        function toggle(): void { Ui.mc = !Ui.mc }
    }
    IpcHandler {
        target: "genie"
        function minimize(): void { Ui.minimizeWindow(Hyprland.activeToplevel) }
        function toggleEffect(): void { Ui.genie = !Ui.genie }
    }
    IpcHandler {
        target: "shell"
        function logout(): void { Ui.exec("hyprctl dispatch 'hl.dsp.exit()'") }
    }
}
