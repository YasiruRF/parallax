import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

// One transparent layer per screen holds every popover. Clicking outside, or Escape, closes them.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: Ui.pop !== "" && Ui.popScreen === modelData.name || closing.running
            WlrLayershell.namespace: "parallax-pop"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: Ui.pop !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            // keep the window alive while the leave animation plays
            Timer { id: closing; interval: Theme.base }
            Connections { target: Ui; function onPopChanged() { if (Ui.pop === "") closing.restart() } }

            // input is limited to the area below the bar, so the bar stays clickable (switch popovers with one click)
            Item { id: catcher; y: 34; width: parent.width; height: parent.height - 34 }
            mask: Region { item: catcher }
            MouseArea { anchors.fill: catcher; onClicked: Ui.pop = "" }
            Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: Ui.pop = "" }

            // ---------- logo menu ----------
            Pop {
                name: "logo"; popWidth: 300; align: "left"; hostWidth: win.width
                Row {
                    spacing: 12; leftPadding: 10; topPadding: 8; bottomPadding: 10
                    Rectangle {
                        width: 46; height: 46; radius: 13; color: Theme.ink; border.width: 1; border.color: Theme.hairline; clip: true
                        Image { anchors.centerIn: parent; width: 42; height: 42; fillMode: Image.PreserveAspectFit; sourceSize.height: 168; smooth: true; source: Qt.resolvedUrl("assets/logo/mark.svg") }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Text { text: "PARALLAX"; color: Theme.offwhite; font.family: Theme.fontDisplay; font.weight: Font.ExtraBold; font.pixelSize: 22; font.letterSpacing: 1 }
                        Label { text: "Ubuntu 24.04 · Hyprland"; mono: true; caps: true; color: Theme.mute; font.pixelSize: 10; font.letterSpacing: 1.2 }
                    }
                }
                Column {
                    id: stats
                    width: parent.width; leftPadding: 10; spacing: 9; bottomPadding: 4
                    property real cpu: 0; property real memU: 0; property real memT: 1; property real dU: 0; property real dT: 1
                    Process {
                        id: statProc
                        command: ["sh", "-c", "a=$(awk '/^cpu /{print $2+$3+$4+$7+$8, $2+$3+$4+$5+$6+$7+$8}' /proc/stat); sleep 0.3; b=$(awk '/^cpu /{print $2+$3+$4+$7+$8, $2+$3+$4+$5+$6+$7+$8}' /proc/stat); echo $a $b; awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t, t-a}' /proc/meminfo; df -k --output=size,used / | tail -1"]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const l = text.trim().split("\n"), c = l[0].split(" ").map(Number), m = l[1].split(" ").map(Number), d = l[2].trim().split(/\s+/).map(Number)
                                stats.cpu = (c[2] - c[0]) / Math.max(1, c[3] - c[1]); stats.memT = m[0]; stats.memU = m[1]; stats.dT = d[0]; stats.dU = d[1]
                            }
                        }
                    }
                    Connections { target: Ui; function onPopChanged() { if (Ui.pop === "logo") statProc.running = true } }
                    Repeater {
                        model: [
                            { k: "CPU", v: () => Math.round(stats.cpu * 100) + "%", f: () => stats.cpu },
                            { k: "Memory", v: () => (stats.memU / 1048576).toFixed(1) + " / " + Math.round(stats.memT / 1048576) + " GB", f: () => stats.memU / stats.memT },
                            { k: "Disk", v: () => Math.round(stats.dU / 1048576) + " / " + Math.round(stats.dT / 1048576) + " GB", f: () => stats.dU / stats.dT }
                        ]
                        Item {
                            required property var modelData
                            width: stats.width - 20; height: 28
                            Sub { text: modelData.k; leftPadding: 0; topPadding: 0; bottomPadding: 0 }
                            Label { anchors.right: parent.right; text: modelData.v(); mono: true; font.pixelSize: 11 }
                            Rectangle { y: 22; width: parent.width; height: 2; radius: 1; color: Theme.hairline
                                Rectangle { width: parent.width * modelData.f(); height: 2; radius: 1; color: Theme.accent } }
                        }
                    }
                }
                Rule {}
                PRow { title: "About This Computer"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center about") } }
                PRow { title: "System Settings…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center") } }
                PRow { title: "Software…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-software || snap-store") } }
                PRow { title: "Recent Items"; meta: "›"; onClicked: { Ui.pop = ""; Ui.exec("nautilus recent:///") } }
                Rule {}
                Row {
                    width: parent.width; spacing: 4
                    Repeater {
                        model: [ { n: "Lock", i: "lock", c: "parallax-lock" }, { n: "Sleep", i: "moon", c: "systemctl suspend" },
                                 { n: "Restart", i: "restart", c: "systemctl reboot" }, { n: "Shut down", i: "power", c: "systemctl poweroff" } ]
                        Hit {
                            required property var modelData
                            width: (parent.width - 12) / 4; height: 56; radius: 12
                            onClicked: { Ui.pop = ""; Ui.exec(modelData.c) }
                            Column { anchors.centerIn: parent; spacing: 6
                                Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.i; size: 18; color: parent.parent.fg }
                                Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.n; mono: true; font.pixelSize: 10; color: parent.parent.hovered ? Theme.hoverFg : Theme.mute } }
                        }
                    }
                }
                Rule {}
                PRow { title: "Log Out…"; meta: "Super+Shift+Q"; onClicked: { Ui.pop = ""; Ui.exec("hyprctl dispatch 'hl.dsp.exit()'") } }
                Rule {}
                Item { width: parent.width; height: 30
                    Row { anchors.centerIn: parent; spacing: 10
                        Label { text: "Made by"; mono: true; caps: true; color: Theme.mute; font.pixelSize: 10; font.letterSpacing: 1.5; anchors.verticalCenter: parent.verticalCenter }
                        Image { height: 16; width: 56; fillMode: Image.PreserveAspectFit; smooth: true; opacity: 0.85; source: Qt.resolvedUrl("assets/logo/praxis-white.png") } }
                    MouseArea { anchors.fill: parent; onClicked: Ui.exec("xdg-open https://praxiscompetitive.site") } }
            }

            // ---------- battery ----------
            Pop {
                name: "bat"; popWidth: 300; align: "right"; hostWidth: win.width
                readonly property var dev: UPower.displayDevice
                Sub { text: "Battery" }
                Text { leftPadding: 10; bottomPadding: 8; text: Math.round(parent.parent.dev.percentage * 100) + "%"; color: Theme.offwhite; font.family: Theme.fontUi; font.weight: Font.DemiBold; font.pixelSize: 20 }
                Item { width: parent.width; height: 20; Sl { x: 10; width: parent.width - 20; readOnly: true; value: parent.parent.parent.dev.percentage } }
                PRow { title: "Power source"; meta: UPower.onBattery ? "Battery" : "Power adapter" }
                PRow { title: "Time remaining"
                    meta: { const s = parent.parent.dev.timeToEmpty > 0 ? parent.parent.dev.timeToEmpty : parent.parent.dev.timeToFull; return s > 0 ? Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + " min" : "…" } }
                Rule {}
                PRow { title: "Low Power Mode"; hoverable: true
                    Sw { on: Ui.lowPower; onToggled: { Ui.lowPower = !Ui.lowPower; Ui.exec("powerprofilesctl set " + (Ui.lowPower ? "power-saver" : "balanced")) } } }
                Rule {}
                PRow { title: "Battery Settings…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center power") } }
            }

            // ---------- notification centre ----------
            Pop {
                name: "nc"; popWidth: Math.min(740, win.width - 16); align: "center"; hostWidth: win.width
                Row {
                    width: parent.width
                    Column { width: parent.width - 300
                        Sub { text: "Today"; leftPadding: 10 }
                        Text { leftPadding: 10; text: Qt.formatDate(new Date(), "dddd, d MMMM"); color: Theme.offwhite; font.family: Theme.fontUi; font.weight: Font.DemiBold; font.pixelSize: 20; bottomPadding: 8 } }
                    PRow { width: 300; title: "Do Not Disturb"; sub: Ui.dnd ? "On" : "Off"; id: dndRow
                        leading: [ Ring { icon: "moon"; on: Ui.dnd; hot: dndRow.hovered; onToggled: Ui.dnd = !Ui.dnd } ]
                        Sw { on: Ui.dnd; onToggled: Ui.dnd = !Ui.dnd } }
                }
                Row {
                    width: parent.width
                    Column { width: 310; leftPadding: 0
                        property date shown: new Date()
                        id: cal
                        Item { width: parent.width - 8; height: 32
                            Hit { width: 24; height: 24; radius: 12; anchors.verticalCenter: parent.verticalCenter; onClicked: cal.shown = new Date(cal.shown.getFullYear(), cal.shown.getMonth() - 1, 1)
                                Label { anchors.centerIn: parent; text: "‹"; color: parent.hovered ? Theme.hoverFg : Theme.mute } }
                            Label { anchors.centerIn: parent; text: Qt.formatDate(cal.shown, "MMMM yyyy"); font.weight: Font.DemiBold }
                            Hit { width: 24; height: 24; radius: 12; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onClicked: cal.shown = new Date(cal.shown.getFullYear(), cal.shown.getMonth() + 1, 1)
                                Label { anchors.centerIn: parent; text: "›"; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
                        Grid {
                            columns: 7; spacing: 2; width: 302
                            Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                                Label { required property string modelData; width: 40; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; mono: true; color: Theme.mute; font.pixelSize: 10 } }
                            Repeater {
                                model: 42
                                Hit {
                                    required property int index
                                    readonly property date d: new Date(cal.shown.getFullYear(), cal.shown.getMonth(), 1 - ((new Date(cal.shown.getFullYear(), cal.shown.getMonth(), 1).getDay() + 6) % 7) + index)
                                    readonly property bool today: d.toDateString() === new Date().toDateString()
                                    width: 40; height: 28; radius: 14
                                    idle: today ? Theme.accent : "transparent"
                                    Label { anchors.centerIn: parent; text: parent.d.getDate(); font.pixelSize: 12; font.weight: parent.today ? Font.DemiBold : Font.Medium
                                        color: parent.hovered || parent.today ? Theme.hoverFg : parent.d.getMonth() === cal.shown.getMonth() ? Theme.offwhite : Theme.mute } }
                            }
                        }
                    }
                    Rectangle { width: 1; height: 330; color: Theme.hairline }
                    Column { width: parent.width - 311; leftPadding: 8
                        Item { width: parent.width - 8; height: 28
                            Sub { text: "Notifications"; leftPadding: 2 }
                            Hit { anchors.right: parent.right; width: clearT.width + 16; height: 22; radius: 8; onClicked: Notifs.clear()
                                Label { id: clearT; anchors.centerIn: parent; text: "Clear"; mono: true; font.pixelSize: 11; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
                        ListView {
                            width: parent.width - 8; height: 290; clip: true; opacity: Ui.dnd ? 0.4 : 1
                            model: Notifs.items
                            delegate: PRow {
                                required property var modelData
                                required property int index
                                title: modelData.summary; sub: modelData.body !== "" ? modelData.body : modelData.app; meta: Notifs.ago(modelData.at)
                                leading: [ Rectangle { width: 30; height: 30; radius: 9; color: Theme.raise; border.width: 1; border.color: Theme.hairline
                                    Glyph { anchors.centerIn: parent; name: "bell"; size: 16 } } ]
                                onClicked: Notifs.dismiss(index)
                            }
                            Label { anchors.centerIn: parent; visible: Notifs.items.length === 0; text: "No new notifications"; color: Theme.mute }
                        }
                    }
                }
            }

            // ---------- to-do ----------
            Pop {
                name: "todo"; popWidth: 340; align: "center"; hostWidth: win.width
                Item { width: parent.width; height: 28
                    Sub { text: "To-do"; leftPadding: 10 }
                    Hit { anchors.right: parent.right; width: tdT.width + 16; height: 22; radius: 8; onClicked: Ui.clearDone()
                        Label { id: tdT; anchors.centerIn: parent; text: "Clear done"; mono: true; font.pixelSize: 11; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
                Rectangle {
                    x: 6; width: parent.width - 12; height: 34; radius: 10; color: Theme.raise
                    border.width: input.activeFocus ? 1.5 : 1; border.color: input.activeFocus ? Theme.accent : Theme.hairline
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 12; rightMargin: 52 }
                        verticalAlignment: Text.AlignVCenter
                        color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium
                        maximumLength: 80; selectByMouse: true
                        Keys.onEscapePressed: Ui.pop = ""
                        onAccepted: { if (text.trim() !== "") { Ui.addTodo(text.trim()); text = "" } }
                        Connections { target: Ui; function onPopChanged() { if (Ui.pop === "todo") input.forceActiveFocus() } }
                        Label { visible: !input.text && !input.activeFocus; text: "Add a task"; color: Theme.mute }
                    }
                    Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "Enter"; mono: true; font.pixelSize: 11; color: Theme.mute }
                }
                Item { width: 1; height: 8 }
                ListView {
                    width: parent.width; height: Math.min(300, contentHeight); clip: true
                    model: Ui.todos
                    delegate: PRow {
                        required property var modelData
                        required property int index
                        title: modelData.t
                        fg: modelData.done ? (hovered ? Theme.hoverFg : Theme.mute) : (hovered ? Theme.hoverFg : Theme.offwhite)
                        leading: [ Rectangle { width: 16; height: 16; radius: 5; color: modelData.done ? Theme.accent : "transparent"
                            border.width: modelData.done ? 0 : 1.5; border.color: Theme.hairlineStrong
                            Glyph { anchors.centerIn: parent; visible: modelData.done; name: "check"; size: 12; color: Theme.textOnAccent } } ]
                        onClicked: m => { if (m.button === Qt.RightButton) Ui.removeTodo(index); else Ui.toggleTodo(index) }
                    }
                }
                Label { visible: Ui.todos.length === 0; width: parent.width; horizontalAlignment: Text.AlignHCenter; padding: 20; text: "Nothing to do"; color: Theme.mute }
            }

            // ---------- control center ----------
            Pop {
                id: ccPop
                name: "cc"; popWidth: 340; align: "right"; hostWidth: win.width
                readonly property var wifiDev: { const d = Networking.devices.values; for (let i = 0; i < d.length; i++) if (d[i].type === DeviceType.Wifi) return d[i]; return null }
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property var player: Mpris.players.values.length ? Mpris.players.values[0] : null
                PwObjectTracker { objects: [ccPop.sink] }

                Item {
                    id: viewport
                    width: parent.width; clip: true
                    height: ccPop.pageHeight()
                    Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                    Row {
                        id: track
                        x: -viewport.width * ["main", "wifi", "bt", "sound"].indexOf(Ui.ccPage)
                        Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }

                        // main
                        Column { id: pgMain; width: viewport.width
                            Sub { text: "Control Center"; leftPadding: 10 }
                            PRow { id: rWifi; leading: [ Ring { icon: "wifi"; on: Networking.wifiEnabled; hot: rWifi.hovered; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled } ]
                                title: "Wi-Fi  ›"; boldTitle: true; sub: !Networking.wifiEnabled ? "Off" : ccPop.wifiDev && ccPop.wifiDev.connected ? "Connected" : "Not connected"; onClicked: Ui.ccPage = "wifi" }
                            PRow { id: rBt; leading: [ Ring { icon: "bluetooth"; on: ccPop.adapter && ccPop.adapter.enabled; hot: rBt.hovered; onToggled: if (ccPop.adapter) ccPop.adapter.enabled = !ccPop.adapter.enabled } ]
                                title: "Bluetooth  ›"; boldTitle: true; sub: ccPop.adapter && ccPop.adapter.enabled ? "On" : "Off"; onClicked: Ui.ccPage = "bt" }
                            PRow { id: rFocus; leading: [ Ring { icon: "moon"; on: Ui.focusMode; hot: rFocus.hovered; onToggled: Ui.focusMode = !Ui.focusMode } ]
                                title: "Focus"; boldTitle: true; sub: Ui.focusMode ? "On" : "Off"; onClicked: Ui.focusMode = !Ui.focusMode }
                            PRow { id: rMirror; leading: [ Ring { icon: "mirror"; on: Ui.mirroring; hot: rMirror.hovered; onToggled: Ui.toggleMirror() } ]
                                title: "Mirror"; boldTitle: true; sub: !Ui.canMirror ? "Not connected" : Ui.mirroring ? "Mirroring" : "Off"; onClicked: Ui.toggleMirror() }
                            PRow { leading: [ Ring { icon: "funnel" } ]
                                title: "Minimise effect"; boldTitle: true; sub: Ui.genie ? "Genie" : "Scale"; onClicked: Ui.genie = !Ui.genie
                                Sw { on: Ui.genie; onToggled: Ui.genie = !Ui.genie } }
                            PRow { leading: [ Ring { icon: "pointer" } ]
                                title: "Shake to find pointer"; boldTitle: true; sub: Ui.shake ? "On" : "Off"; onClicked: Ui.shake = !Ui.shake
                                Sw { on: Ui.shake; onToggled: Ui.shake = !Ui.shake } }
                            Rule {}
                            Item { width: parent.width; height: 48
                                Sub { text: "Display"; leftPadding: 10; topPadding: 0 }
                                Label { anchors { right: parent.right; rightMargin: 10 } text: Math.round(Ui.brightness * 100) + "%"; mono: true; font.pixelSize: 11 }
                                Sl { x: 10; y: 22; width: parent.width - 20; value: Ui.brightness; onMoved: v => Ui.brightness = Math.max(0.05, v) } }
                            Item { width: parent.width; height: 48
                                Sub { text: "Sound  ›"; leftPadding: 10; topPadding: 0; MouseArea { anchors.fill: parent; onClicked: Ui.ccPage = "sound" } }
                                Label { anchors { right: parent.right; rightMargin: 10 } text: ccPop.sink ? Math.round(ccPop.sink.audio.volume * 100) + "%" : "–"; mono: true; font.pixelSize: 11 }
                                Sl { x: 10; y: 22; width: parent.width - 20; value: ccPop.sink ? ccPop.sink.audio.volume : 0; onMoved: v => { if (ccPop.sink) ccPop.sink.audio.volume = v } } }
                            Rule {}
                            PRow { leading: [ Rectangle { width: 30; height: 30; radius: 9; color: Theme.ink; border.width: 1; border.color: Theme.hairline; clip: true
                                    Image { anchors.centerIn: parent; width: 27; height: 27; fillMode: Image.PreserveAspectFit; sourceSize.height: 108; smooth: true; source: Qt.resolvedUrl("assets/logo/mark.svg") } } ]
                                title: ccPop.player ? ccPop.player.trackTitle : "Not playing"; sub: ccPop.player ? ccPop.player.trackArtist : "Music"
                                onClicked: if (ccPop.player) ccPop.player.togglePlaying() }
                        }
                        // wifi
                        Column { id: pgWifi; width: viewport.width
                            Item { width: parent.width; height: 34
                                Hit { x: 0; y: 4; width: bw.width + 16; height: 26; radius: 8; onClicked: Ui.ccPage = "main"
                                    Row { id: bw; anchors.centerIn: parent; spacing: 6; Glyph { name: "chevron-left"; size: 13; color: parent.parent.fg } Label { text: "Wi-Fi"; font.weight: Font.DemiBold; color: parent.parent.fg } } }
                                Sw { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } on: Networking.wifiEnabled; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled } }
                            Column { width: parent.width; opacity: Networking.wifiEnabled ? 1 : 0.35
                                Repeater {
                                    model: ccPop.wifiDev ? ccPop.wifiDev.networks : null
                                    PRow { required property var modelData; title: modelData.name; meta: modelData.connected ? "connected" : modelData.known ? "known" : ""
                                        onClicked: if (!modelData.connected) modelData.connect()
                                        Glyph { name: "wifi"; size: 16; color: parent ? parent.parent.parent.fg : Theme.offwhite; opacity: 0.4 + 0.6 * modelData.signalStrength } }
                                }
                                Rule {}
                                PRow { title: "Network Settings…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center wifi") } } }
                        }
                        // bluetooth
                        Column { id: pgBt; width: viewport.width
                            Item { width: parent.width; height: 34
                                Hit { x: 0; y: 4; width: bb.width + 16; height: 26; radius: 8; onClicked: Ui.ccPage = "main"
                                    Row { id: bb; anchors.centerIn: parent; spacing: 6; Glyph { name: "chevron-left"; size: 13; color: parent.parent.fg } Label { text: "Bluetooth"; font.weight: Font.DemiBold; color: parent.parent.fg } } }
                                Sw { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } on: ccPop.adapter && ccPop.adapter.enabled; onToggled: if (ccPop.adapter) ccPop.adapter.enabled = !ccPop.adapter.enabled } }
                            Sub { text: "My devices" }
                            Repeater {
                                model: ccPop.adapter ? ccPop.adapter.devices : null
                                PRow { required property var modelData; visible: modelData.paired; height: visible ? 34 : 0
                                    title: modelData.name; meta: modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "connected") : "not connected"
                                    onClicked: modelData.connected = !modelData.connected }
                            }
                            Rule {}
                            PRow { title: "Bluetooth Settings…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center bluetooth") } }
                        }
                        // sound
                        Column { id: pgSound; width: viewport.width
                            Item { width: parent.width; height: 34
                                Hit { x: 0; y: 4; width: bs.width + 16; height: 26; radius: 8; onClicked: Ui.ccPage = "main"
                                    Row { id: bs; anchors.centerIn: parent; spacing: 6; Glyph { name: "chevron-left"; size: 13; color: parent.parent.fg } Label { text: "Sound"; font.weight: Font.DemiBold; color: parent.parent.fg } } } }
                            Item { width: parent.width; height: 48
                                Sub { text: "Volume"; leftPadding: 10; topPadding: 0 }
                                Label { anchors { right: parent.right; rightMargin: 10 } text: ccPop.sink ? Math.round(ccPop.sink.audio.volume * 100) + "%" : "–"; mono: true; font.pixelSize: 11 }
                                Sl { x: 10; y: 22; width: parent.width - 20; value: ccPop.sink ? ccPop.sink.audio.volume : 0; onMoved: v => { if (ccPop.sink) ccPop.sink.audio.volume = v } } }
                            Rule {}
                            Sub { text: "Output" }
                            Repeater {
                                model: Pipewire.nodes
                                PRow { required property var modelData; visible: modelData.isSink && !modelData.isStream; height: visible ? 34 : 0
                                    title: modelData.description; meta: modelData === ccPop.sink ? "selected" : ""
                                    onClicked: Pipewire.preferredDefaultAudioSink = modelData }
                            }
                            Rule {}
                            PRow { title: "Sound Settings…"; onClicked: { Ui.pop = ""; Ui.exec("gnome-control-center sound") } }
                        }
                    }
                }
                function pageHeight() {
                    return Ui.ccPage === "main" ? pgMain.implicitHeight : Ui.ccPage === "wifi" ? pgWifi.implicitHeight : Ui.ccPage === "bt" ? pgBt.implicitHeight : pgSound.implicitHeight
                }
            }
        }
    }
}
