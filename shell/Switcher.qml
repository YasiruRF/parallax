import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Alt+Tab, as on Windows: hold Alt, Tab steps through windows in focus-history order, letting go of Alt switches.
// A quick Alt+Tab tap swaps to the previous window without showing anything (the panel appears after 120ms of holding).
// Keys arrive as Hyprland global shortcuts (hypr/hyprland.lua), so this surface never takes keyboard focus.
Scope {
    id: sw

    property bool open: false
    property var list: []
    property int index: 0

    function step(d) {
        if (!open) {
            list = Ui.windowsByRecent()
            if (list.length === 0) return
            index = list.length > 1 ? (d > 0 ? 1 : list.length - 1) : 0
            open = true
            reveal.restart()
            return
        }
        if (list.length) index = (index + d + list.length) % list.length
    }
    function commit() {
        if (!open) return
        const t = list[index]
        close()
        Ui.focusWindow(t)
    }
    function close() { open = false; reveal.stop(); shown = false }

    property bool shown: false
    Timer { id: reveal; interval: 120; onTriggered: sw.shown = sw.open }

    GlobalShortcut { name: "switchNext"; onPressed: sw.step(1) }
    GlobalShortcut { name: "switchPrev"; onPressed: sw.step(-1) }
    // Alt is released: the bind fires on release, which arrives here as "released" (and "pressed" on some setups)
    GlobalShortcut { name: "switchCommit"; onPressed: sw.commit(); onReleased: sw.commit() }
    GlobalShortcut { name: "switchCancel"; onPressed: sw.close() }

    PanelWindow {
        id: win
        screen: {
            const m = Hyprland.focusedMonitor
            const s = Quickshell.screens
            for (let i = 0; i < s.length; i++) if (m && s[i].name === m.name) return s[i]
            return s[0]
        }
        visible: sw.shown
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: Math.min(card.implicitWidth, screen ? screen.width - 80 : 1600)
        implicitHeight: card.height
        WlrLayershell.namespace: "parallax-pop"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Glass {
            id: card
            readonly property int tileW: 220
            readonly property int tileH: 160
            implicitWidth: strip.implicitWidth + 24
            width: win.width
            height: tileH + 24 + 30
            radius: 18
            fill: Theme.menuBg

            ListView {
                id: strip
                x: 12; y: 12
                width: parent.width - 24; height: card.tileH + 30
                implicitWidth: sw.list.length * (card.tileW + 8) - 8
                orientation: ListView.Horizontal
                spacing: 8
                interactive: false
                model: sw.shown ? sw.list : []
                currentIndex: sw.index
                highlightMoveDuration: Theme.fast
                preferredHighlightBegin: width / 2 - card.tileW / 2
                preferredHighlightEnd: width / 2 + card.tileW / 2
                highlightRangeMode: ListView.ApplyRange

                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool sel: index === sw.index
                    readonly property var entry: DesktopEntries.heuristicLookup(Ui.appId(modelData))
                    width: card.tileW; height: card.tileH + 30

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: tile.sel ? Theme.accent : hov.containsMouse ? Theme.raise : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                    }
                    Row {
                        x: 10; y: 6; spacing: 8; width: parent.width - 20; height: 20
                        Image {
                            width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                            sourceSize: Qt.size(36, 36); smooth: true
                            source: Quickshell.iconPath(tile.entry && tile.entry.icon ? tile.entry.icon : Ui.appId(tile.modelData), "application-x-executable")
                        }
                        Label {
                            width: parent.width - 26; anchors.verticalCenter: parent.verticalCenter
                            text: tile.modelData.title || (tile.entry ? tile.entry.name : Ui.appId(tile.modelData))
                            elide: Text.ElideRight; font.pixelSize: 12
                            color: tile.sel ? Theme.textOnAccent : Theme.offwhite
                        }
                    }
                    Rectangle {
                        x: 8; y: 30; width: parent.width - 16; height: card.tileH - 8
                        radius: 8; color: Theme.ink; clip: true
                        ScreencopyView {      // keeps the window's aspect ratio inside the frame
                            anchors.centerIn: parent
                            captureSource: tile.modelData.wayland
                            live: false
                            constraintSize: Qt.size(parent.width, parent.height)
                        }
                        Label { anchors.centerIn: parent; visible: Ui.hidden(tile.modelData); text: "Minimised"; mono: true; caps: true; font.pixelSize: 10; color: Theme.mute }
                    }
                    MouseArea {
                        id: hov
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: { sw.index = tile.index; sw.commit() }
                    }
                }
            }
        }
    }
}
