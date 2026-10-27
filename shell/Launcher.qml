import QtQuick
import Quickshell
import Quickshell.Wayland

// Spotlight (Super+S) and Launchpad (tap Super, or the dock): full-screen overlays as in preview/index.html.
// The overlay fades over --t-base; Spotlight's box settles from translateY(-10px) scale(.97), Launchpad's grid from scale(1.05)
// over --t-slow. The compositor blurs what is behind (layer rule for parallax-launcher); the surface only exists while open.
Scope {
    id: l

    function matches(q, all) {
        const apps = DesktopEntries.applications.values, s = q.trim().toLowerCase()
        if (s === "" && !all) return []
        const out = []
        for (let i = 0; i < apps.length; i++) {
            const e = apps[i]
            if (e.noDisplay) continue
            const n = e.name.toLowerCase()
            if (s === "" || n.indexOf(s) >= 0 || (e.genericName || "").toLowerCase().indexOf(s) >= 0 || (e.keywords || []).join(" ").toLowerCase().indexOf(s) >= 0)
                out.push({ e: e, rank: n.indexOf(s) === 0 ? 0 : 1 })
        }
        out.sort((a, b) => a.rank - b.rank || a.e.name.localeCompare(b.e.name))
        const seen = {}
        return out.map(x => x.e).filter(e => seen[e.name] ? false : (seen[e.name] = true))
    }
    // a tiny calculator: "2*(3+4)" offers 14 (Enter copies it)
    function calc(q) {
        if (!/^[0-9+\-*/().%\s^]+$/.test(q) || !/[+\-*/%^]/.test(q)) return ""
        try { const v = Function('"use strict"; return (' + q.replace(/\^/g, "**") + ")")(); return isFinite(v) ? String(v) : "" } catch (e) { return "" }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: Ui.launcher !== "" || fade.running
            WlrLayershell.namespace: "parallax-launcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: Ui.launcher !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            property string mode: ""                     // keeps the last mode while fading out
            readonly property bool spot: mode === "spotlight"
            readonly property bool pad: mode === "launchpad"
            property real amount: Ui.launcher !== "" ? 1 : 0
            property real settle: Ui.launcher !== "" ? 1 : 0
            Behavior on amount { NumberAnimation { id: fade; duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
            Behavior on settle { NumberAnimation { duration: win.pad ? Theme.slow : Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }

            Connections {
                target: Ui
                function onLauncherChanged() {
                    if (Ui.launcher === "") return
                    win.mode = Ui.launcher
                    field.text = Ui.launcher === "spotlight" ? Ui.searchSeed : ""; Ui.searchSeed = ""; padField.text = ""; list.currentIndex = 0
                    ;(Ui.launcher === "spotlight" ? field : padField).forceActiveFocus()
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(11 / 255, 11 / 255, 12 / 255, win.pad ? 0.55 : 0.35)
                opacity: win.amount
                MouseArea { anchors.fill: parent; onClicked: Ui.launcher = "" }
            }

            // ---------- spotlight ----------
            Glass {
                id: box
                visible: win.spot
                width: Math.min(620, win.width * 0.92)
                height: 56 + (list.count > 0 ? results.height : 0)
                x: (win.width - width) / 2
                y: Math.round(win.height * 0.18)
                opacity: win.amount
                radius: 16
                fill: Qt.rgba(17 / 255, 17 / 255, 19 / 255, 0.88)
                transform: [ Scale { origin.x: box.width / 2; origin.y: box.height / 2; xScale: 0.97 + 0.03 * win.settle; yScale: xScale }, Translate { y: -10 * (1 - win.settle) } ]
                Shadow { radius: 16 }
                readonly property string calcResult: l.calc(field.text)
                readonly property var hits: l.matches(field.text, false).slice(0, 6)
                Item {
                    width: parent.width; height: parent.height; clip: true
                    TextInput {
                        id: field
                        x: 20; width: parent.width - 40; height: 56
                        verticalAlignment: Text.AlignVCenter
                        color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 20; font.weight: Font.Medium; font.variableAxes: ({ "wght": Font.Medium })
                        selectionColor: Theme.accent
                        onTextChanged: list.currentIndex = 0
                        Keys.onEscapePressed: Ui.launcher = ""
                        Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                        Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                        Keys.onReturnPressed: list.launch()
                        Keys.onEnterPressed: list.launch()
                        Text { renderType: Text.NativeRendering; anchors.verticalCenter: parent.verticalCenter; visible: field.text === ""; text: "Spotlight Search"; color: Theme.mute
                            font.family: Theme.fontUi; font.pixelSize: 20; font.weight: Font.Medium; font.variableAxes: ({ "wght": Font.Medium }) }
                    }
                    Column {
                        id: results
                        y: 56; width: parent.width
                        Repeater {
                            id: list
                            property int currentIndex: 0
                            model: box.calcResult !== "" ? [{ calc: true }] : box.hits
                            function launch() {
                                const m = model[currentIndex]
                                if (!m) return
                                if (m.calc) { Ui.exec("printf %s '" + box.calcResult + "' | wl-copy"); Ui.launcher = ""; return }
                                Ui.launchEntry(m); Ui.launcher = ""
                            }
                            // #results div: padding 9px 20px, hairline on top, red when selected or hovered
                            delegate: Hit {
                                required property var modelData
                                required property int index
                                width: results.width; height: 35; radius: 0
                                active: index === list.currentIndex
                                onClicked: { list.currentIndex = index; list.launch() }
                                Rectangle { width: parent.width; height: 1; color: Theme.hairline }
                                Image { x: 20; width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter; visible: !modelData.calc && !!modelData.icon
                                    source: visible ? Quickshell.iconPath(modelData.icon, "application-x-executable") : ""; sourceSize: Qt.size(40, 40); smooth: true; asynchronous: true }
                                Label { x: modelData.calc ? 20 : 50; anchors.verticalCenter: parent.verticalCenter; text: modelData.calc ? "= " + box.calcResult : modelData.name; color: parent.fg }
                                Label { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: modelData.calc ? "Copy" : "Application"
                                    mono: true; caps: true; font.pixelSize: 11; font.letterSpacing: 1.5; color: parent.hovered || parent.active ? Theme.hoverFg : Theme.mute }
                            }
                        }
                    }
                }
            }

            // ---------- launchpad ----------
            Item {
                visible: win.pad
                anchors.fill: parent
                opacity: win.amount
                Rectangle {
                    id: search
                    y: 56; width: 300; height: 32; radius: 8; color: Theme.raise; border.width: 1; border.color: Theme.hairline
                    x: (parent.width - width) / 2
                    TextInput {
                        id: padField
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        verticalAlignment: Text.AlignVCenter
                        color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; font.variableAxes: ({ "wght": Font.Medium })
                        selectionColor: Theme.accent
                        Keys.onEscapePressed: Ui.launcher = ""
                        Keys.onReturnPressed: { const m = l.matches(text, true); if (m.length) { Ui.launchEntry(m[0]); Ui.launcher = "" } }
                        Label { anchors.verticalCenter: parent.verticalCenter; visible: padField.text === ""; text: "Search"; color: Theme.mute }
                    }
                }
                // .lp: min(860px, 90vw) wide, 7 columns, gaps 34px (rows) and 10px; 72px letter tiles, radius 18
                GridView {
                    id: grid
                    readonly property real gw: Math.min(860, parent.width * 0.9)
                    y: 56 + 32 + 40
                    width: gw + 10; height: parent.height - y - 40
                    x: (parent.width - gw) / 2
                    cellWidth: (gw + 10) / 7; cellHeight: 72 + 8 + 16 + 34
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    transformOrigin: Item.Top
                    scale: 1.05 - 0.05 * win.settle
                    model: win.pad ? l.matches(padField.text, true) : []
                    delegate: Item {
                        id: cell
                        required property var modelData
                        width: grid.cellWidth; height: grid.cellHeight
                        readonly property bool hot: cm.containsMouse
                        // the app's recoloured MacTahoe icon; the letter tile only for apps the theme has none for
                        readonly property string iconSrc: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                        Item {
                            id: tile
                            x: (parent.width - 10 - width) / 2
                            width: 72; height: 72
                            scale: cm.pressed ? 0.92 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                            Image { visible: cell.iconSrc !== ""; anchors.fill: parent; source: cell.iconSrc; sourceSize: Qt.size(144, 144); smooth: true; asynchronous: true }
                            Rectangle {
                                visible: cell.iconSrc === ""
                                anchors.fill: parent; radius: 18
                                color: cell.hot ? Theme.hoverBg : Theme.raise
                                border.width: 1; border.color: cell.hot ? "transparent" : Theme.hairline
                                Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                Text { renderType: Text.NativeRendering; anchors.centerIn: parent; text: cell.modelData.name.charAt(0).toUpperCase(); color: cell.hot ? Theme.hoverFg : Theme.offwhite
                                    font.family: Theme.fontDisplay; font.weight: Font.ExtraBold; font.pixelSize: 28 }
                            }
                        }
                        Label { anchors { top: tile.bottom; topMargin: 8 } x: 0; width: parent.width - 10; horizontalAlignment: Text.AlignHCenter
                            text: cell.modelData.name; font.pixelSize: 12; elide: Text.ElideRight }
                        MouseArea { id: cm; x: tile.x; width: 72; height: 72 + 8 + 16; hoverEnabled: true; onClicked: { Ui.launchEntry(cell.modelData); Ui.launcher = "" } }
                    }
                }
            }
        }
    }
}
