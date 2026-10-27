//@ pragma UseQApplication
//@ pragma IconTheme Parallax
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// parallax shell: wallpaper, bar, dock, popovers, launcher, Mission Control, notifications. One process.
ShellRoot {
    Wallpaper {}
    MissionControl {}   // before Bar and Dock: same layer, created first, so it stays underneath them
    Bar {}
    Dock {}
    Popovers {}
    Launcher {}
    Toast {}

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
        function minimize(): void {
            const t = Hyprland.activeToplevel
            if (t) Ui.plugin(["minimize", t.address])
        }
        function toggleEffect(): void { Ui.genie = !Ui.genie }
    }
    IpcHandler {
        target: "shell"
        function logout(): void { Ui.exec("hyprctl dispatch 'hl.dsp.exit()'") }
    }
}
