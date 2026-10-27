import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Mission Control (design: preview/index.html "mission control"). The windows of the current desktop fly from where they are
// into a grid of live thumbnails; the four desktops sit in a strip above, each with a miniature of its windows.
// Clicking a window focuses it and closes the overview; clicking a desktop switches to it and stays in the overview.
// It exists only while open or animating; a layer rule (order) keeps it under the bar and dock.
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: Ui.mc || amount > 0.001
            mask: Region { item: Ui.mc ? full : none }
            WlrLayershell.namespace: "parallax-mc"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: Ui.mc ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Item { id: full; anchors.fill: parent }
            // window rectangles (at/size) come from Hyprland's IPC, fetched once each time the overview opens
            Connections { target: Ui; function onMcChanged() { if (Ui.mc) Hyprland.refreshToplevels() } }
            Item { id: none; width: 0; height: 0 }

            property real amount: Ui.mc ? 1 : 0
            Behavior on amount { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
            readonly property bool shown: amount > 0.001

            // windows per desktop (hidden/minimised ones, which live on a special workspace, are skipped)
            function winsOn(id) {
                const out = [], t = Hyprland.toplevels.values
                for (let i = 0; i < t.length; i++) {
                    if (t[i].workspace && t[i].workspace.id === id && t[i].wayland) out.push(t[i])
                }
                return out
            }
            readonly property int curWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
            readonly property var wins: winsOn(curWs)

            // grid area, exactly as the design: left 70, top 176, bottom margin 120
            readonly property real aL: 70
            readonly property real aT: 176
            readonly property real aW: width - 140
            readonly property real aH: height - 176 - 120
            readonly property int n: wins.length
            readonly property int cols: Math.max(1, Math.ceil(Math.sqrt(n * aW / Math.max(1, aH))))
            readonly property int rows: Math.max(1, Math.ceil(n / cols))
            readonly property real cw: aW / cols
            readonly property real ch: aH / rows

            Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: win.amount; MouseArea { anchors.fill: parent; enabled: Ui.mc; onClicked: Ui.mc = false } }
            // Escape closes; typing starts a search, like GNOME's Activities overview
            Item { anchors.fill: parent; focus: Ui.mc; Keys.onEscapePressed: Ui.mc = false
                Keys.onPressed: e => { if (e.text.length === 1 && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { Ui.searchSeed = e.text; Ui.mc = false; Ui.launcher = "spotlight"; e.accepted = true } } }

            // desktops strip: 156x92 each, 14px apart, with a miniature of every window on that desktop
            Row {
                y: 46 - 24 * (1 - win.amount); anchors.horizontalCenter: parent.horizontalCenter; spacing: 14; opacity: win.amount
                Repeater {
                    model: 4
                    Rectangle {
                        id: space
                        required property int index
                        readonly property bool on: win.curWs === index + 1
                        readonly property real k: 156 / win.width
                        width: 156; height: 92; radius: 12; color: Theme.ink; clip: true
                        Image { anchors.fill: parent; source: Qt.resolvedUrl("assets/wallpapers/parallax-ink.webp"); fillMode: Image.PreserveAspectCrop; sourceSize.width: 320; asynchronous: true }
                        Repeater {
                            model: win.shown ? win.winsOn(space.index + 1) : []
                            Rectangle {
                                required property var modelData
                                readonly property var o: modelData.lastIpcObject
                                x: ((o.at ? o.at[0] : 0) - win.modelData.x) * space.k; y: ((o.at ? o.at[1] : 0) - win.modelData.y) * space.k
                                width: (o.size ? o.size[0] : 0) * space.k; height: (o.size ? o.size[1] : 0) * space.k
                                radius: 2; color: Qt.rgba(236 / 255, 236 / 255, 233 / 255, 0.28)
                                border.width: 0.5; border.color: Qt.rgba(1, 1, 1, 0.35)
                            }
                        }
                        Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.width: ma.containsMouse || on ? 2 : 1
                            border.color: ma.containsMouse ? Theme.hoverBg : on ? Theme.accent : Theme.hairline }
                        Label { anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter } text: "Desktop " + (index + 1); mono: true; caps: true; font.pixelSize: 9; font.letterSpacing: 1.2 }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: Ui.mc; onClicked: Ui.gotoWorkspace(index + 1) }
                    }
                }
            }

            // windows: the same ones, moving from their real rectangle into their grid cell
            Repeater {
                model: win.shown ? win.wins : []
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property var o: modelData.lastIpcObject
                    readonly property real ww: o.size ? o.size[0] : 400
                    readonly property real wh: o.size ? o.size[1] : 300
                    readonly property real ox: (o.at ? o.at[0] : 0) - win.modelData.x
                    readonly property real oy: (o.at ? o.at[1] : 0) - win.modelData.y
                    readonly property int c: index % win.cols
                    readonly property int r: Math.floor(index / win.cols)
                    readonly property int inRow: r === win.rows - 1 ? win.n - r * win.cols : win.cols
                    readonly property real fit: Math.min(1, (win.cw - 40) / ww, (win.ch - 64) / wh)
                    // centre of the cell; the last row is centred
                    readonly property real tx: win.aL + (win.cols - inRow) * win.cw / 2 + (c + 0.5) * win.cw
                    readonly property real ty: win.aT + (r + 0.5) * win.ch
                    x: ox + (tx - ww / 2 - ox) * win.amount
                    y: oy + (ty - wh / 2 - oy) * win.amount
                    width: ww; height: wh
                    transformOrigin: Item.Center
                    scale: 1 + (fit - 1) * win.amount
                    opacity: win.amount

                    ScreencopyView { anchors.fill: parent; captureSource: cell.modelData.wayland; live: Ui.mc }
                    Rectangle { anchors.fill: parent; radius: Theme.radiusWindow; color: "transparent"; border.width: 3 / Math.max(0.1, cell.fit); border.color: Theme.accent; visible: hov.containsMouse }
                    MouseArea {
                        id: hov; anchors.fill: parent; hoverEnabled: true; enabled: Ui.mc
                        onClicked: { Ui.mc = false; Ui.hypr('hl.dsp.focus({ window = "address:0x' + cell.modelData.address.replace(/^0x/, "") + '" })') }
                    }
                }
            }
            // titles live outside the scaled items so they keep their size, centred under each window
            Repeater {
                model: win.shown ? win.wins : []
                Label {
                    required property var modelData
                    required property int index
                    readonly property int c: index % win.cols
                    readonly property int r: Math.floor(index / win.cols)
                    readonly property int inRow: r === win.rows - 1 ? win.n - r * win.cols : win.cols
                    readonly property var o: modelData.lastIpcObject
                    readonly property real fit: Math.min(1, (win.cw - 40) / (o.size ? o.size[0] : 400), (win.ch - 64) / (o.size ? o.size[1] : 300))
                    x: win.aL + (win.cols - inRow) * win.cw / 2 + (c + 0.5) * win.cw - width / 2
                    y: win.aT + (r + 0.5) * win.ch + (o.size ? o.size[1] : 300) * fit / 2 + 10
                    text: modelData.title; wght: Font.DemiBold; opacity: win.amount
                    horizontalAlignment: Text.AlignHCenter; width: Math.min(implicitWidth, win.cw - 20); elide: Text.ElideRight
                }
            }
        }
    }
}
