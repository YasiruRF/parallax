import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Mission Control: windows of the current desktop move from where they are into a grid (live thumbnails),
// with the four desktops in a strip above. Click a window to focus it, a desktop to switch.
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
            WlrLayershell.namespace: "parallax-mc"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: Ui.mc ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            property real amount: Ui.mc ? 1 : 0
            Behavior on amount { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }

            readonly property var wins: {
                const out = [], t = Hyprland.toplevels.values, ws = Hyprland.focusedWorkspace
                for (let i = 0; i < t.length; i++) {
                    const o = t[i].lastIpcObject
                    if (ws && o.workspace && o.workspace.id === ws.id && t[i].wayland) out.push(t[i])
                }
                return out
            }
            // grid cells below the desktops strip
            readonly property int cols: Math.max(1, Math.ceil(Math.sqrt(wins.length * win.width / Math.max(1, win.height - 220))))
            readonly property int rows: Math.max(1, Math.ceil(wins.length / cols))
            readonly property real cellW: (width - 120) / cols
            readonly property real cellH: (height - 240) / rows

            Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: win.amount; MouseArea { anchors.fill: parent; onClicked: Ui.mc = false } }
            Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: Ui.mc = false }

            // desktops strip
            Row {
                y: 46 - 24 * (1 - win.amount); anchors.horizontalCenter: parent.horizontalCenter; spacing: 14; opacity: win.amount
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        readonly property bool on: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === index + 1
                        width: 156; height: 92; radius: 12; color: Theme.ink; clip: true
                        Image { anchors.fill: parent; source: Qt.resolvedUrl("../assets/wallpapers/parallax-ink.webp"); fillMode: Image.PreserveAspectCrop; sourceSize.width: 320 }
                        Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border.width: ma.containsMouse ? 2 : on ? 2 : 1; border.color: ma.containsMouse ? Theme.hoverBg : on ? Theme.accent : Theme.hairline }
                        Label { anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter } text: "Desktop " + (index + 1); mono: true; caps: true; font.pixelSize: 9; font.letterSpacing: 1.2 }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { Ui.gotoWorkspace(index + 1); Ui.mc = false } }
                    }
                }
            }

            // windows: animate from their real rectangle into their grid cell
            Repeater {
                model: win.wins
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property var o: modelData.lastIpcObject
                    readonly property real ww: o.size ? o.size[0] : 400
                    readonly property real wh: o.size ? o.size[1] : 300
                    readonly property real fit: Math.min((win.cellW - 40) / ww, (win.cellH - 56) / wh, 1)
                    readonly property real gx: 60 + (index % win.cols) * win.cellW + (win.cellW - ww * fit) / 2
                    readonly property real gy: 150 + Math.floor(index / win.cols) * win.cellH + (win.cellH - 40 - wh * fit) / 2
                    readonly property real ox: o.at ? o.at[0] : 0
                    readonly property real oy: o.at ? o.at[1] : 0
                    x: ox + (gx - ox) * win.amount
                    y: oy + (gy - oy) * win.amount
                    width: ww; height: wh
                    transformOrigin: Item.TopLeft
                    scale: 1 + (fit - 1) * win.amount
                    opacity: win.amount

                    ScreencopyView {
                        id: view
                        anchors.fill: parent
                        captureSource: cell.modelData.wayland
                        live: Ui.mc
                    }
                    Rectangle { anchors.fill: parent; radius: Theme.radiusWindow; color: "transparent"; border.width: 3 / Math.max(0.1, cell.fit); border.color: Theme.accent; visible: hov.containsMouse }
                    MouseArea {
                        id: hov; anchors.fill: parent; hoverEnabled: true
                        onClicked: { Ui.mc = false; Ui.hypr('hl.dsp.focus({ window = "address:0x' + cell.modelData.address.replace(/^0x/, "") + '" })') }
                    }
                    Label {
                        y: cell.wh + 10 / cell.fit; anchors.horizontalCenter: parent.horizontalCenter
                        scale: 1 / cell.fit; transformOrigin: Item.Top
                        text: cell.modelData.title; font.weight: Font.DemiBold; opacity: win.amount
                    }
                }
            }
        }
    }
}
