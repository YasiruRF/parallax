import QtQuick
import Quickshell
import Quickshell.Wayland

// Spotlight (Super+Space) and Launchpad (Super+L / dock): both are blurred full-screen overlays that fade in.
Scope {
    id: l

    function matches(q) {
        const all = DesktopEntries.applications.values, s = q.trim().toLowerCase()
        const out = []
        for (let i = 0; i < all.length; i++) {
            const e = all[i]
            if (e.noDisplay) continue
            const n = e.name.toLowerCase()
            if (s === "" || n.indexOf(s) >= 0 || (e.genericName || "").toLowerCase().indexOf(s) >= 0 || (e.keywords || []).join(" ").toLowerCase().indexOf(s) >= 0)
                out.push({ e: e, rank: n.indexOf(s) === 0 ? 0 : 1 })
        }
        out.sort((a, b) => a.rank - b.rank || a.e.name.localeCompare(b.e.name))
        return out.map(x => x.e)
    }
    // a tiny calculator: "2*(3+4)" shows 14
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

            readonly property bool spot: Ui.launcher === "spotlight"
            readonly property bool pad: Ui.launcher === "launchpad"
            property real amount: Ui.launcher !== "" ? 1 : 0
            Behavior on amount { NumberAnimation { id: fade; duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }

            Connections { target: Ui; function onLauncherChanged() { if (Ui.launcher !== "") { field.text = ""; padField.text = ""; list.currentIndex = 0; (Ui.launcher === "spotlight" ? field : padField).forceActiveFocus() } } }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(11 / 255, 11 / 255, 12 / 255, win.pad ? 0.55 : 0.35)
                opacity: win.amount
                MouseArea { anchors.fill: parent; onClicked: Ui.launcher = "" }
            }
            Item { anchors.fill: parent; Keys.onEscapePressed: Ui.launcher = ""; focus: true }

            // ---------- spotlight ----------
            Glass {
                id: box
                visible: win.spot || (fade.running && Ui.launcher === "")
                width: Math.min(620, win.width * 0.92)
                height: input.height + (list.count > 0 ? results.height : 0)
                x: (win.width - width) / 2
                y: win.height * 0.18 - 10 * (1 - win.amount)
                scale: 0.97 + 0.03 * win.amount
                opacity: win.amount
                radius: 16
                fill: Qt.rgba(17 / 255, 17 / 255, 19 / 255, 0.88)
                clip: true
                readonly property string calcResult: l.calc(field.text)
                property var hits: l.matches(field.text)
                Column {
                    width: parent.width
                    Item {
                        id: input
                        width: parent.width; height: 56
                        TextInput {
                            id: field
                            anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                            verticalAlignment: Text.AlignVCenter
                            color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 20; font.weight: Font.Medium
                            onTextChanged: list.currentIndex = 0
                            Keys.onEscapePressed: Ui.launcher = ""
                            Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                            Keys.onReturnPressed: list.launch()
                            Label { visible: field.text === ""; text: "Spotlight Search"; color: Theme.mute; font.pixelSize: 20 }
                        }
                    }
                    Item {
                        id: results
                        width: parent.width
                        height: Math.min(8, list.count) * 38
                        clip: true
                        ListView {
                            id: list
                            anchors.fill: parent
                            model: box.calcResult !== "" ? [{ calc: true }] : box.hits.slice(0, 40)
                            currentIndex: 0
                            function launch() {
                                const m = model[currentIndex]
                                if (!m) return
                                if (m.calc) { Ui.exec("printf %s '" + box.calcResult + "' | wl-copy"); Ui.launcher = ""; return }
                                m.execute(); Ui.launcher = ""
                            }
                            delegate: Hit {
                                required property var modelData
                                required property int index
                                width: ListView.view.width; height: 38; radius: 0
                                active: ListView.isCurrentItem
                                onClicked: { list.currentIndex = index; list.launch() }
                                Rectangle { width: parent.width; height: 1; color: Theme.hairline; visible: !(parent.hovered || parent.active) }
                                Label { x: 20; anchors.verticalCenter: parent.verticalCenter; text: modelData.calc ? "= " + box.calcResult : modelData.name; color: parent.fg }
                                Label { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: modelData.calc ? "Copy" : "Application"; mono: true; caps: true; font.pixelSize: 11
                                    color: parent.hovered || parent.active ? Theme.hoverFg : Theme.mute }
                            }
                        }
                    }
                }
            }

            // ---------- launchpad ----------
            Item {
                visible: win.pad || (fade.running && Ui.launcher === "")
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
                        color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium
                        Keys.onEscapePressed: Ui.launcher = ""
                        Keys.onReturnPressed: { const m = l.matches(text); if (m.length) { m[0].execute(); Ui.launcher = "" } }
                        Label { visible: padField.text === ""; text: "Search"; color: Theme.mute }
                    }
                }
                GridView {
                    id: grid
                    y: 128
                    width: Math.min(860, parent.width * 0.9); height: parent.height - 160
                    x: (parent.width - width) / 2
                    cellWidth: width / 7; cellHeight: 120
                    clip: true
                    scale: 1.05 - 0.05 * win.amount
                    model: l.matches(padField.text)
                    delegate: Item {
                        required property var modelData
                        width: grid.cellWidth; height: grid.cellHeight
                        Item {
                            id: ic
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 72; height: 72
                            scale: icm.containsMouse ? 1.08 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                            Image { anchors.fill: parent; sourceSize: Qt.size(288, 288); smooth: true; mipmap: true
                                source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                            MouseArea { id: icm; anchors.fill: parent; hoverEnabled: true; onClicked: { modelData.execute(); Ui.launcher = "" } }
                        }
                        Label { anchors { top: ic.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter } width: parent.width - 12; horizontalAlignment: Text.AlignHCenter
                            text: modelData.name; font.pixelSize: 12; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
}
