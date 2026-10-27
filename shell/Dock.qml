import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Floating dock at the bottom: glass pill, 52px tiles, 8px gaps, hover magnification.
Scope {
    id: dock

    // pinned apps follow preview/index.html; `ids` match Wayland app ids (lowercase)
    readonly property var pinned: [
        { name: "Launchpad", glyph: "launchpad", cmd: "", ids: [], special: "launchpad" },
        { name: "Files", glyph: "folder", cmd: "nautilus", ids: ["org.gnome.nautilus", "nautilus"] },
        { name: "Browser", glyph: "globe", cmd: "firefox", ids: ["firefox", "firefox_firefox"] },
        { name: "Terminal", glyph: "terminal", cmd: "x-terminal-emulator", ids: ["org.gnome.terminal", "gnome-terminal-server", "kitty", "alacritty"] },
        { name: "Code", glyph: "code", cmd: "code", ids: ["code", "code-url-handler"] },
        { name: "Settings", glyph: "settings", cmd: "gnome-control-center", ids: ["org.gnome.settings", "gnome-control-center"] }
    ]

    function windowsFor(ids) {
        const out = [], t = Hyprland.toplevels.values
        for (let i = 0; i < t.length; i++) {
            const c = String(t[i].lastIpcObject["class"] || "").toLowerCase()
            if (ids.indexOf(c) >= 0) out.push(t[i])
        }
        return out
    }
    function isMinimized(w) { const ws = w.lastIpcObject.workspace; return ws && String(ws.name).indexOf("special:minimized") === 0 }

    // running apps that are not pinned
    readonly property var extra: {
        const known = {}, out = [], t = Hyprland.toplevels.values
        pinned.forEach(p => p.ids.forEach(i => known[i] = true))
        for (let i = 0; i < t.length; i++) {
            const c = String(t[i].lastIpcObject["class"] || "").toLowerCase()
            if (c !== "" && !known[c]) { known[c] = true; out.push(c) }
        }
        return out
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { bottom: true }
            margins { bottom: 10 }
            implicitWidth: strip.width + 20 + 120
            implicitHeight: 52 + 16 + 52
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: glass }
            WlrLayershell.namespace: "parallax-dock"
            WlrLayershell.layer: WlrLayer.Top

            // entrance: rises from below on first show
            property real rise: 40
            opacity: 0
            Component.onCompleted: enter.start()
            ParallelAnimation {
                id: enter
                PauseAnimation { duration: 150 }
                NumberAnimation { target: win; property: "opacity"; to: 1; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
                NumberAnimation { target: win; property: "rise"; to: 0; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
            }

            Glass {
                id: glass
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -win.rise
                width: strip.width + 20
                height: 68
                radius: Theme.radiusDock
                fill: Theme.dockBg

                Row {
                    id: strip
                    x: 10; y: 8
                    spacing: 8

                    Repeater {
                        model: dock.pinned
                        DockItem {
                            id: pin
                            required property var modelData
                            readonly property var wins: dock.windowsFor(modelData.ids)
                            label: modelData.name
                            glyph: modelData.glyph
                            running: wins.length > 0
                            minimized: wins.length > 0 && wins.every(w => dock.isMinimized(w))
                            onActivated: dock.activate(pin, modelData, wins)
                            Tip { text: pin.label; shown: pin.hot; inv: 1 / pin.s }
                        }
                    }
                    Repeater {
                        model: dock.extra
                        DockItem {
                            id: ex
                            required property string modelData
                            readonly property var wins: dock.windowsFor([modelData])
                            label: modelData
                            themeIcon: modelData
                            running: true
                            minimized: wins.length > 0 && wins.every(w => dock.isMinimized(w))
                            onActivated: dock.activate(ex, { cmd: "", ids: [modelData] }, wins)
                            Tip { text: ex.label; shown: ex.hot; inv: 1 / ex.s }
                        }
                    }
                    Rectangle { width: 1; height: 40; anchors.verticalCenter: parent.verticalCenter; color: Theme.hairline }
                    DockItem {
                        id: trash
                        label: "Trash"; glyph: "trash"
                        onActivated: { bounce(); Ui.exec("nautilus trash:///") }
                        Tip { text: trash.label; shown: trash.hot; inv: 1 / trash.s }
                    }
                }

                // pointer tracking: centres are read when the pointer enters (scaling does not move layout)
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    property var centres: []
                    function items() { const a = []; for (let i = 0; i < strip.children.length; i++) if (strip.children[i].isDockItem === true) a.push(strip.children[i]); return a }
                    onEntered: centres = items().map(it => it.mapToItem(glass, it.width / 2, 0).x)
                    onPositionChanged: m => {
                        const its = items()
                        let best = 1e9, hot = -1
                        for (let i = 0; i < its.length; i++) {
                            const d = m.x - (centres[i] !== undefined ? centres[i] : 0)
                            its[i].target = 1 + 0.75 * Math.exp(-(d * d) / 6050)
                            if (Math.abs(d) < best) { best = Math.abs(d); hot = i }
                        }
                        its.forEach((it, i) => it.hot = i === hot)
                    }
                    onExited: items().forEach(it => { it.target = 1; it.hot = false })
                }
            }
        }
    }

    function activate(item, def, wins) {
        if (def.special === "launchpad") { Ui.launcher = Ui.launcher === "launchpad" ? "" : "launchpad"; return }
        if (wins.length === 0) { item.bounce(); if (def.cmd) Ui.exec(def.cmd); return }
        const w = wins[0]
        if (isMinimized(w)) Ui.plugin(["restore", w.address])
        else if (w.activated) Ui.plugin(["minimize", w.address])
        else Ui.hypr('hl.dsp.focus({ window = "address:0x' + w.address.replace(/^0x/, "") + '" })')
    }
}
