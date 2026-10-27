import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQml

// Floating dock at the bottom: glass pill, 52px tiles, 8px gaps, hover magnification.
Scope {
    id: dock

    // pinned apps follow preview/index.html (icons: recoloured MacTahoe names in the Parallax theme); `ids` match Wayland app ids (lowercase)
    readonly property var pinned: [
        { name: "Launchpad", icon: "com.system76.CosmicLauncher", cmd: "", ids: [], special: "launchpad" },
        { name: "Files", icon: "org.gnome.Nautilus", cmd: "nautilus", ids: ["org.gnome.nautilus", "nautilus"] },
        { name: "Browser", icon: "firefox", cmd: "firefox", ids: ["firefox", "firefox_firefox"] },
        { name: "Terminal", icon: "org.gnome.Terminal", cmd: "x-terminal-emulator", ids: ["org.gnome.terminal", "gnome-terminal-server", "kitty", "alacritty"] },
        { name: "Code", icon: "visual-studio-code", cmd: "code", ids: ["code", "code-url-handler", "code-insiders", "com.visualstudio.code"] },
        { name: "Settings", icon: "org.gnome.Settings", cmd: "gnome-control-center", ids: ["org.gnome.settings", "gnome-control-center"] }
    ]

    // right-click menu (DockMenu.qml): which icon it belongs to, what it can do, and where it opens
    property var menuItem: null
    property var menuDef: null
    property var menuScreen: null
    property real menuX: 0
    function openMenu(win, item, def) {
        if (menuItem === item) { menuItem = null; return }
        item.hot = false
        menuDef = def
        menuScreen = win.screen
        menuX = (win.screen.width - win.width) / 2 + item.mapToItem(win.contentItem, item.width / 2, 0).x   // the dock is centred
        menuItem = item
    }
    DockMenu { owner: dock }

    // a window belongs to an icon by its Wayland app id; hidden ones (minimised, Show desktop) count as minimised
    function windowsFor(ids) { return Hyprland.toplevels.values.filter(t => ids.indexOf(Ui.appId(t)) >= 0) }

    // running apps that are not pinned
    readonly property var extra: {
        const known = {}, out = [], t = Hyprland.toplevels.values
        pinned.forEach(p => p.ids.forEach(i => known[i] = true))
        for (let i = 0; i < t.length; i++) {
            const c = Ui.appId(t[i])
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
            implicitHeight: 160          // pill (68) + room for the 1.75x magnified icons and their tooltips
            exclusiveZone: 72            // maximised and snapped windows stop above the dock (zone + the 10px margin)
            color: "transparent"
            // input and hover cover the pill plus the space the magnified icons grow into, so the zoom does not collapse
            Item { id: hitArea; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: -win.rise; width: glass.width; height: glass.height + 48 }
            mask: Region { item: hitArea }
            WlrLayershell.namespace: "parallax-dock"
            WlrLayershell.layer: WlrLayer.Top

            // tell the plugin where each icon is, so minimise flies a window into the right one
            function items() { const a = []; for (let i = 0; i < strip.children.length; i++) if (strip.children[i].isDockItem === true) a.push(strip.children[i]); return a }
            function publish() {
                if (modelData !== Quickshell.screens[0]) return
                const ox = modelData.x + (modelData.width - win.width) / 2, oy = modelData.y + modelData.height - 10 - win.height
                items().forEach(it => {
                    const p = it.mapToItem(win.contentItem, 0, 0)
                    it.ids.forEach(id => Ui.plugin(["icon", id, Math.round(ox + p.x), Math.round(oy + p.y), 52, 52]))
                })
            }
            Timer { id: pub; interval: 400; onTriggered: win.publish() }
            Connections { target: strip; function onWidthChanged() { pub.restart() } }
            Connections { target: Hyprland.toplevels; function onValuesChanged() { pub.restart() } }

            // entrance (dockIn): rises 40px and fades in over --t-slow after a .15s pause, once the start-up splash has handed off
            property real rise: 40
            property real fadeIn: 0
            Component.onCompleted: pub.restart()
            property bool entered: false
            function enterNow() { if (!entered && !Ui.splash) { entered = true; enter.start() } }
            Connections { target: Ui; function onSplashChanged() { win.enterNow() } }
            Timer { running: true; interval: 50; onTriggered: win.enterNow() }
            SequentialAnimation {
                id: enter
                PauseAnimation { duration: 150 }
                ParallelAnimation {
                    NumberAnimation { target: win; property: "fadeIn"; to: 1; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
                    NumberAnimation { target: win; property: "rise"; to: 0; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
                }
            }

            Glass {
                id: glass
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -win.rise
                opacity: win.fadeIn
                width: strip.width + 20
                height: 68
                radius: Theme.radiusDock
                fill: Theme.dockBg
                Shadow { small: true; radius: Theme.radiusDock }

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
                            ids: modelData.ids
                            icon: modelData.icon
                            running: wins.length > 0
                            minimized: wins.length > 0 && wins.every(w => Ui.hidden(w))
                            onActivated: dock.activate(pin, modelData, wins)
                            onLaunchNew: { pin.bounce(); if (modelData.cmd) Ui.launch(modelData.cmd) }
                            onMenuRequested: dock.openMenu(win, pin, { kind: modelData.special || "app", cmd: modelData.cmd })
                            Tip { text: pin.label; shown: pin.hot && dock.menuItem !== pin; inv: 1 / pin.s }
                        }
                    }
                    Repeater {
                        model: dock.extra
                        DockItem {
                            id: ex
                            required property string modelData
                            readonly property var wins: dock.windowsFor([modelData])
                            readonly property var entry: DesktopEntries.heuristicLookup(modelData)
                            label: entry ? entry.name : modelData
                            ids: [modelData]
                            icon: entry && entry.icon ? entry.icon : modelData
                            running: true
                            minimized: wins.length > 0 && wins.every(w => Ui.hidden(w))
                            onActivated: dock.activate(ex, { cmd: "", ids: [modelData] }, wins)
                            onMenuRequested: dock.openMenu(win, ex, { kind: "app", cmd: "", entry: ex.entry })
                            Tip { text: ex.label; shown: ex.hot && dock.menuItem !== ex; inv: 1 / ex.s }
                        }
                    }
                    Item { width: 5; height: 52; Rectangle { x: 2; y: 6; width: 1; height: 40; color: Theme.hairline } }   // .sep: margin 6px 2px
                    DockItem {
                        id: trash
                        label: "Trash"; icon: "user-trash"
                        onActivated: { bounce(); Ui.launch("nautilus trash:///") }
                        onMenuRequested: dock.openMenu(win, trash, { kind: "trash" })
                        Tip { text: trash.label; shown: trash.hot && dock.menuItem !== trash; inv: 1 / trash.s }
                    }
                }

            }

            // pointer tracking: centres are read when the pointer enters (scaling does not move layout)
            MouseArea {
                anchors.fill: hitArea
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                property var centres: []
                onEntered: centres = win.items().map(it => it.mapToItem(hitArea, it.width / 2, 0).x)
                onPositionChanged: m => {
                    const its = win.items()
                    let best = 1e9, hot = -1
                    for (let i = 0; i < its.length; i++) {
                        const d = m.x - (centres[i] !== undefined ? centres[i] : 0)
                        its[i].target = 1 + 0.75 * Math.exp(-(d * d) / 6050)
                        if (Math.abs(d) < best) { best = Math.abs(d); hot = i }
                    }
                    its.forEach((it, i) => it.hot = i === hot)
                }
                onExited: win.items().forEach(it => { it.target = 1; it.hot = false })
            }
        }
    }

    // Windows taskbar behaviour: not running -> launch; running -> bring its most recent window forward;
    // already in front -> minimise it (or, with several windows, step to the next one). Middle-click opens a new one.
    function activate(item, def, wins) {
        if (def.special === "launchpad") { Ui.launcher = Ui.launcher === "launchpad" ? "" : "launchpad"; return }
        if (wins.length === 0) { item.bounce(); if (def.cmd) Ui.launch(def.cmd); return }
        const rank = t => { const i = Ui.mru.indexOf(String(t.address)); return i < 0 ? 1e6 : i }
        const byRecent = wins.slice().sort((a, b) => rank(a) - rank(b))
        const front = byRecent[0]
        if (front.activated && !Ui.hidden(front)) {
            if (byRecent.length > 1) Ui.focusWindow(byRecent[byRecent.length - 1])
            else Ui.minimizeWindow(front)
        } else Ui.focusWindow(front)
    }

    // Super+1..9: the Nth app in the dock (Launchpad not counted), like the Windows taskbar
    Instantiator {
        model: 9
        delegate: GlobalShortcut {
            required property int index
            name: "dock" + (index + 1)
            onPressed: {
                const apps = dock.pinned.filter(p => !p.special)
                if (index >= apps.length) return
                const p = apps[index]
                dock.activate({ bounce: () => {} }, p, dock.windowsFor(p.ids))
            }
        }
    }
}
