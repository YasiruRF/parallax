import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

// The popovers of one screen (created by Bar.qml), each its own small surface (Pop.qml).
// Layout and sizes follow preview/index.html (.menu, .pop, #pBat, #pCC, #pNC, #pTodo) exactly.
Scope {
    id: root
    required property var screen
    property var barWindow

    // .menu .it: 5px 10px, radius 10, label left, mono hint right
    component MenuItem: Hit {
        id: mi
        property string title
        property string hint
        width: parent ? parent.width : 288
        height: 27
        radius: 10
        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: mi.title; color: mi.fg }
        Label { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: mi.hint; mono: true; font.pixelSize: 11; color: mi.hovered ? Theme.hoverFg : Theme.mute }
    }
    // .ctl: a labelled slider, padding 6 10 8
    component Ctl: Item {
        id: ctl
        property string label
        property real value: 0
        property bool readOnly: false
        property bool opens: false
        signal moved(real v)
        signal open()
        width: parent ? parent.width : 300
        height: (label !== "" ? 6 + 13 : 0) + (readOnly ? 12 : 20) + 8
        Sub { visible: ctl.label !== ""; x: 10; y: 6; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0; text: ctl.label + (ctl.opens ? "  ›" : "")
            MouseArea { anchors.fill: parent; enabled: ctl.opens; onClicked: ctl.open() } }
        Label { visible: ctl.label !== ""; anchors { right: parent.right; rightMargin: 10 } y: 6; text: Math.round(ctl.value * 100) + "%"; mono: true; font.pixelSize: 11 }
        Sl { x: 10; y: ctl.label !== "" ? 19 : 0; width: parent.width - 20; readOnly: ctl.readOnly; value: ctl.value; onMoved: v => ctl.moved(v) }
    }
    // .pop h5 on a Control Center sub-page: "‹  Title" back button, optional switch on the right
    component PageHead: Item {
        id: ph
        property string title
        default property alias trailing: tailSlot.data
        width: parent ? parent.width : 324
        height: 13 * 1.3 + 12 + 4
        Hit { x: 0; y: 3; width: bt.implicitWidth + 16; height: 23; radius: 8; onClicked: Ui.ccPage = "main"
            Label { id: bt; anchors.centerIn: parent; text: "‹  " + ph.title; wght: Font.DemiBold; color: parent.fg } }
        Item { id: tailSlot; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
    }
    // a stroke glyph sized like the preview's 16px row icons
    component RowIco: Glyph { size: 16 }

    // ---------- logo menu (.menu) ----------
    Pop {
        name: "logo"; popWidth: 300; align: "left"; screen: root.screen; barWindow: root.barWindow
        pad: 6; cardRadius: 18; fill: Theme.menuBg; smallShadow: true; originX: 20
        Row {
            spacing: 12; leftPadding: 10; topPadding: 8; bottomPadding: 10
            Rectangle {
                width: 46; height: 46; radius: 13; color: Theme.ink; border.width: 1; border.color: Theme.hairline; clip: true
                Image { anchors.centerIn: parent; width: 42; height: 42; fillMode: Image.PreserveAspectFit; sourceSize.width: 84; smooth: true; source: Qt.resolvedUrl("assets/logo/mark.svg") }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Text { renderType: Text.NativeRendering; text: "PARALLAX"; color: Theme.offwhite; font.family: Theme.fontDisplay; font.weight: Font.ExtraBold; font.pixelSize: 22; font.letterSpacing: 1; lineHeightMode: Text.FixedHeight; lineHeight: 22 }
                Label { text: "Ubuntu 24.04 · Hyprland"; mono: true; caps: true; color: Theme.mute; font.pixelSize: 10; font.letterSpacing: 1.2 }
            }
        }
        Column {
            id: stats
            width: parent.width; leftPadding: 10; rightPadding: 10; topPadding: 2; bottomPadding: 4; spacing: 9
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
                    width: stats.width - 20; height: 21
                    Label { y: 1; text: modelData.k; mono: true; caps: true; color: Theme.mute; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Label { anchors.right: parent.right; text: modelData.v(); mono: true; font.pixelSize: 11 }
                    Rectangle { y: 19; width: parent.width; height: 2; radius: 1; color: Theme.hairline
                        Rectangle { width: parent.width * Math.min(1, modelData.f()); height: 2; radius: 1; color: Theme.accent } }
                }
            }
        }
        Rule { inset: 8 }
        MenuItem { title: "About This Computer"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center about") } }
        MenuItem { title: "System Settings…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center") } }
        MenuItem { title: "Software…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-software || snap-store") } }
        MenuItem { title: "Recent Items"; hint: "›"; onClicked: { Ui.pop = ""; Ui.launch("nautilus recent:///") } }
        Rule { inset: 8 }
        Row {
            width: parent.width; spacing: 4
            Repeater {
                model: [ { n: "Lock", i: "lock", c: "parallax-lock" }, { n: "Sleep", i: "moon", c: "systemctl suspend" },
                         { n: "Restart", i: "restart", c: "systemctl reboot" }, { n: "Shut down", i: "power", c: "systemctl poweroff" } ]
                Hit {
                    id: pw
                    required property var modelData
                    width: (parent.width - 12) / 4; height: 9 + 18 + 6 + 13 + 7; radius: 12
                    onClicked: { Ui.pop = ""; Ui.exec(modelData.c) }
                    Glyph { x: (parent.width - 18) / 2; y: 9; name: pw.modelData.i; size: 18; color: pw.fg }
                    Label { y: 33; anchors.horizontalCenter: parent.horizontalCenter; text: pw.modelData.n; mono: true; font.pixelSize: 10; font.letterSpacing: 0.5; color: pw.hovered ? Theme.hoverFg : Theme.mute }
                }
            }
        }
        Rule { inset: 8 }
        MenuItem {
            readonly property string user: { const u = Quickshell.env("USER") || ""; return u.charAt(0).toUpperCase() + u.slice(1) }
            title: "Log Out " + user + "…"; hint: "Ctrl+Alt+Del"
            onClicked: { Ui.pop = ""; Ui.exec("hyprctl dispatch 'hl.dsp.exit()'") }
        }
        Rule { inset: 8 }
        Hit {
            id: foot
            width: parent.width; height: 30; radius: 10
            onClicked: { Ui.pop = ""; Ui.launch("xdg-open https://praxiscompetitive.site") }
            Row { anchors.centerIn: parent; spacing: 10
                Label { anchors.verticalCenter: parent.verticalCenter; text: "Made by"; mono: true; caps: true; font.pixelSize: 10; font.letterSpacing: 1.5; color: foot.hovered ? Theme.hoverFg : Theme.mute }
                Image { anchors.verticalCenter: parent.verticalCenter; height: 16; width: 56; fillMode: Image.PreserveAspectFit; sourceSize.height: 32; smooth: true
                    opacity: foot.hovered ? 1 : 0.85; source: Qt.resolvedUrl("assets/logo/praxis-white.png") } }
        }
    }

    // ---------- battery (#pBat) ----------
    Pop {
        id: batPop
        name: "bat"; popWidth: 300; align: "right"; screen: root.screen; barWindow: root.barWindow
        readonly property var dev: UPower.displayDevice
        property string hog: ""
        Process {
            id: hogProc
            command: ["sh", "-c", "ps -eo comm,%cpu --sort=-%cpu --no-headers | grep -v -e '^ps ' -e '^sh ' -e '^quickshell' -e '^qs ' -e '^Hyprland' | head -1 | awk '{print $1}'"]
            stdout: StdioCollector { onStreamFinished: { const n = text.trim(); batPop.hog = n ? n.charAt(0).toUpperCase() + n.slice(1) : "" } }
        }
        Connections { target: Ui; function onPopChanged() { if (Ui.pop === "bat") hogProc.running = true } }
        Sub { nc: true; text: "Battery" }
        Text { renderType: Text.NativeRendering; leftPadding: 10; bottomPadding: 8; text: Math.round(batPop.dev.percentage * 100) + "%"; color: Theme.offwhite; font.family: Theme.fontUi; font.weight: Font.DemiBold; font.variableAxes: ({ "wght": Font.DemiBold }); font.pixelSize: 20 }
        Ctl { readOnly: true; value: batPop.dev.percentage }
        PRow { title: "Power source"; meta: UPower.onBattery ? "Battery" : "Power adapter" }
        PRow { title: "Time remaining"
            meta: { const s = batPop.dev.timeToEmpty > 0 ? batPop.dev.timeToEmpty : batPop.dev.timeToFull; return s > 0 ? Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + " min" : "…" } }
        Rule {}
        PRow { id: lpm; title: "Low Power Mode"
            Sw { on: Ui.lowPower; hot: lpm.hovered; onToggled: { Ui.lowPower = !Ui.lowPower; Ui.exec("powerprofilesctl set " + (Ui.lowPower ? "power-saver" : "balanced")) } } }
        Rule {}
        Sub { text: "Using significant energy" }
        PRow { title: batPop.hog || "–" }
        Rule {}
        PRow { title: "Battery Settings…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center power") } }
    }

    // ---------- notification centre (#pNC) ----------
    Pop {
        name: "nc"; popWidth: Math.min(740, root.screen.width - 16); align: "center"; screen: root.screen; barWindow: root.barWindow
        Item {
            width: parent.width; height: Math.max(today.height, dndRow.height)
            Column { id: today
                Sub { nc: true; text: "Today" }
                Text { renderType: Text.NativeRendering; leftPadding: 10; bottomPadding: 8; text: Qt.formatDate(new Date(), "dddd d MMMM"); color: Theme.offwhite; font.family: Theme.fontUi; font.weight: Font.DemiBold; font.variableAxes: ({ "wght": Font.DemiBold }); font.pixelSize: 20 } }
            PRow { id: dndRow; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 300
                title: "Do Not Disturb"; sub: Ui.dnd ? "On" : "Off"; onClicked: Ui.dnd = !Ui.dnd
                leading: [ Ring { icon: "moon"; on: Ui.dnd; hot: dndRow.hovered; onToggled: Ui.dnd = !Ui.dnd } ]
                Sw { on: Ui.dnd; hot: dndRow.hovered; onToggled: Ui.dnd = !Ui.dnd } }
        }
        Rule {}
        Row {
            width: parent.width
            Column {
                id: cal
                width: 310; rightPadding: 8
                property int off: 0
                readonly property date shown: new Date(new Date().getFullYear(), new Date().getMonth() + off, 1)
                readonly property int first: (shown.getDay() + 6) % 7
                readonly property int days: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
                Item { width: 302; height: 2 + 24 + 8
                    Hit { x: 4; y: 2; width: 24; height: 24; radius: 12; onClicked: cal.off--
                        Label { anchors.centerIn: parent; text: "‹"; color: parent.hovered ? Theme.hoverFg : Theme.mute } }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 2; height: 24; text: Qt.formatDate(cal.shown, "MMMM yyyy"); wght: Font.DemiBold }
                    Hit { x: 302 - 4 - 24; y: 2; width: 24; height: 24; radius: 12; onClicked: cal.off++
                        Label { anchors.centerIn: parent; text: "›"; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
                Grid {
                    x: 4; columns: 7; spacing: 2; bottomPadding: 4
                    readonly property real cw: (294 - 12) / 7
                    Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                        Label { required property string modelData; width: parent.cw; height: 21; horizontalAlignment: Text.AlignHCenter; text: modelData; mono: true; color: Theme.mute; font.pixelSize: 10 } }
                    Repeater { model: cal.first; Item { width: parent.cw; height: 28 } }
                    Repeater {
                        model: cal.days
                        Hit {
                            required property int index
                            readonly property bool today: cal.off === 0 && index + 1 === new Date().getDate()
                            width: parent.cw; height: 28; radius: 14
                            idle: today ? Theme.accent : "transparent"
                            Label { anchors.centerIn: parent; text: parent.index + 1; font.pixelSize: 12; wght: parent.today ? Font.DemiBold : Font.Medium
                                color: parent.hovered || parent.today ? Theme.hoverFg : Theme.offwhite }
                        }
                    }
                }
            }
            Rectangle { width: 1; height: Math.max(cal.height, notes.height); color: Theme.hairline }
            Column {
                id: notes
                width: parent.width - 311; leftPadding: 8
                Item { width: parent.width - 8; height: 4 + 15 + 4
                    Sub { x: 10; anchors.verticalCenter: parent.verticalCenter; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0; text: "Notifications" }
                    Hit { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: clearT.implicitWidth + 16; height: 18; radius: 8; onClicked: Notifs.clear()
                        Label { id: clearT; anchors.centerIn: parent; text: "Clear"; mono: true; font.pixelSize: 11; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
                ListView {
                    width: parent.width - 8; height: Math.min(330 - 23, Math.max(contentHeight, 60)); clip: true; opacity: Ui.dnd ? 0.4 : 1
                    boundsBehavior: Flickable.StopAtBounds
                    model: Notifs.items
                    delegate: PRow {
                        id: note
                        required property var modelData
                        required property int index
                        boldTitle: true
                        title: modelData.summary; sub: modelData.body !== "" ? modelData.body : modelData.app; meta: hovered ? "" : Notifs.ago(modelData.at)
                        leading: [ Rectangle { width: 30; height: 30; radius: 9; color: Theme.raise; border.width: 1; border.color: Theme.hairline
                            Glyph { anchors.centerIn: parent; name: "bell"; size: 16; color: note.fg } } ]
                        Label { visible: note.hovered; text: "×"; font.pixelSize: 16; color: note.fg; rightPadding: 4; leftPadding: 4 }
                        onClicked: Notifs.dismiss(index)
                    }
                    Label { anchors.centerIn: parent; visible: Notifs.items.length === 0; text: "No new notifications"; color: Theme.mute }
                }
            }
        }
    }

    // ---------- to-do (#pTodo) ----------
    Pop {
        name: "todo"; popWidth: 340; align: "center"; screen: root.screen; barWindow: root.barWindow
        Item { width: parent.width; height: 4 + 15 + 4
            Sub { x: 10; anchors.verticalCenter: parent.verticalCenter; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0; text: "To-do" }
            Hit { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: tdT.implicitWidth + 16; height: 18; radius: 8; onClicked: Ui.clearDone()
                Label { id: tdT; anchors.centerIn: parent; text: "Clear done"; mono: true; font.pixelSize: 11; color: parent.hovered ? Theme.hoverFg : Theme.mute } } }
        Item { width: parent.width; height: 4 + 34 + 8
            Rectangle {
                x: 6; y: 4; width: parent.width - 12; height: 34; radius: 10; color: Theme.raise
                border.width: input.activeFocus ? 1.5 : 1; border.color: input.activeFocus ? Theme.accent : Theme.hairline
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 + enterT.width + 8 }
                    verticalAlignment: Text.AlignVCenter
                    color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; font.variableAxes: ({ "wght": Font.Medium })
                    maximumLength: 80; selectByMouse: true; selectionColor: Theme.accent
                    Keys.onEscapePressed: Ui.pop = ""
                    onAccepted: { if (text.trim() !== "") { Ui.addTodo(text.trim()); text = "" } }
                    Connections { target: Ui; function onPopChanged() { if (Ui.pop === "todo") input.forceActiveFocus() } }
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Add a task"; color: Theme.mute }
                }
                Label { id: enterT; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "Enter" }
            }
        }
        ListView {
            width: parent.width; height: Math.min(300, contentHeight); clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Ui.todos
            delegate: PRow {
                id: td
                required property var modelData
                required property int index
                title: modelData.t
                strike: modelData.done
                titleColor: modelData.done ? (hovered ? Qt.rgba(244 / 255, 241 / 255, 238 / 255, 0.75) : Theme.mute) : fg
                leading: [ Rectangle { width: 16; height: 16; radius: 5
                    color: td.modelData.done ? (td.hovered ? Qt.rgba(1, 1, 1, 0.3) : Theme.accent) : "transparent"
                    border.width: td.modelData.done ? 0 : 1.5; border.color: td.hovered ? Theme.hoverFg : Theme.hairlineStrong
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Glyph { anchors.centerIn: parent; visible: td.modelData.done; name: "check"; size: 12; stroke: 2.4; color: Theme.textOnAccent } } ]
                Label { visible: td.hovered; text: "×"; font.pixelSize: 16; color: td.fg; leftPadding: 4; rightPadding: 4
                    MouseArea { anchors.fill: parent; onClicked: Ui.removeTodo(td.index) } }
                onClicked: Ui.toggleTodo(index)
            }
        }
        Label { visible: Ui.todos.length === 0; width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 20; bottomPadding: 20; text: "Nothing to do"; color: Theme.mute }
    }

    // ---------- control center (#pCC) ----------
    Pop {
        id: ccPop
        name: "cc"; popWidth: 340; align: "right"; screen: root.screen; barWindow: root.barWindow
        readonly property var wifiDev: { const d = Networking.devices.values; for (let i = 0; i < d.length; i++) if (d[i].type === DeviceType.Wifi) return d[i]; return null }
        readonly property var wifiNet: { if (!wifiDev) return null; const n = wifiDev.networks.values; for (let i = 0; i < n.length; i++) if (n[i].connected) return n[i]; return null }
        readonly property var adapter: Bluetooth.defaultAdapter
        readonly property var sink: Pipewire.defaultAudioSink
        readonly property var source: Pipewire.defaultAudioSource
        readonly property var player: Mpris.players.values.length ? Mpris.players.values[0] : null
        PwObjectTracker { objects: [ccPop.sink, ccPop.source] }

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
                    Sub { nc: true; text: "Control Center" }
                    PRow { id: rWifi; boldTitle: true; leading: [ Ring { icon: "wifi"; on: Networking.wifiEnabled; hot: rWifi.hovered; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled } ]
                        title: "Wi-Fi  ›"; sub: !Networking.wifiEnabled ? "Off" : ccPop.wifiNet ? ccPop.wifiNet.name : "Not connected"; onClicked: Ui.ccPage = "wifi" }
                    PRow { id: rBt; boldTitle: true; leading: [ Ring { icon: "bluetooth"; on: !!ccPop.adapter && ccPop.adapter.enabled; hot: rBt.hovered; onToggled: if (ccPop.adapter) ccPop.adapter.enabled = !ccPop.adapter.enabled } ]
                        title: "Bluetooth  ›"; sub: ccPop.adapter && ccPop.adapter.enabled ? "On" : "Off"; onClicked: Ui.ccPage = "bt" }
                    PRow { id: rFocus; boldTitle: true; leading: [ Ring { icon: "moon"; on: Ui.focusMode; hot: rFocus.hovered; onToggled: Ui.focusMode = !Ui.focusMode } ]
                        title: "Focus"; sub: Ui.focusMode ? "On" : "Off"; onClicked: Ui.focusMode = !Ui.focusMode }
                    PRow { id: rMirror; boldTitle: true; leading: [ Ring { icon: "mirror"; on: Ui.mirroring; hot: rMirror.hovered; onToggled: Ui.toggleMirror() } ]
                        title: "Mirror"; sub: !Ui.canMirror ? "Not connected" : Ui.mirroring ? "Mirroring" : "Off"; onClicked: Ui.toggleMirror() }
                    PRow { id: rGenie; boldTitle: true; leading: [ Ring { icon: "funnel"; hot: rGenie.hovered } ]
                        title: "Minimise effect"; sub: Ui.genie ? "Genie" : "Scale"; onClicked: Ui.genie = !Ui.genie
                        Sw { on: Ui.genie; hot: rGenie.hovered; onToggled: Ui.genie = !Ui.genie } }
                    PRow { id: rShake; boldTitle: true; leading: [ Ring { icon: "pointer"; hot: rShake.hovered } ]
                        title: "Shake to find pointer"; sub: Ui.shake ? "On" : "Off"; onClicked: Ui.shake = !Ui.shake
                        Sw { on: Ui.shake; hot: rShake.hovered; onToggled: Ui.shake = !Ui.shake } }
                    Rule {}
                    Ctl { label: "Display"; value: Ui.brightness; onMoved: v => Ui.brightness = Math.max(0.05, v) }
                    Ctl { label: "Sound"; opens: true; onOpen: Ui.ccPage = "sound"; value: ccPop.sink ? ccPop.sink.audio.volume : 0; onMoved: v => { if (ccPop.sink) ccPop.sink.audio.volume = v } }
                    Rule {}
                    PRow { id: rNp; boldTitle: true
                        leading: [ Rectangle { width: 30; height: 30; radius: 9; color: Theme.ink; border.width: 1; border.color: Theme.hairline; clip: true
                            Image { anchors.centerIn: parent; width: 27; height: 27; fillMode: Image.PreserveAspectFit; sourceSize.width: 54; smooth: true; source: Qt.resolvedUrl("assets/logo/mark.svg") } } ]
                        title: ccPop.player ? ccPop.player.trackTitle : "Not playing"; sub: ccPop.player ? ccPop.player.trackArtist : "Music"
                        onClicked: if (ccPop.player) ccPop.player.togglePlaying() }
                }
                // wifi
                Column { id: pgWifi; width: viewport.width
                    PageHead { title: "Wi-Fi"; Sw { on: Networking.wifiEnabled; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled } }
                    Column { width: parent.width; opacity: Networking.wifiEnabled ? 1 : 0.35
                        Sub { text: "Known network"; visible: !!ccPop.wifiNet }
                        PRow { id: knownRow; visible: !!ccPop.wifiNet; title: ccPop.wifiNet ? ccPop.wifiNet.name : ""; meta: "connected"
                            RowIco { name: "wifi"; color: knownRow.fg } }
                        Rule { visible: !!ccPop.wifiNet }
                        Sub { text: "Other networks" }
                        Repeater {
                            model: ccPop.wifiDev ? ccPop.wifiDev.networks : null
                            PRow { id: net; required property var modelData; visible: !modelData.connected; height: visible ? implicitHeight : 0
                                title: modelData.name; meta: modelData.known ? "known" : ""
                                onClicked: modelData.connect()
                                RowIco { name: "wifi"; color: net.fg; opacity: 0.4 + 0.6 * net.modelData.signalStrength } }
                        }
                        Rule {}
                        PRow { title: "Network Settings…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center wifi") } } }
                }
                // bluetooth
                Column { id: pgBt; width: viewport.width
                    PageHead { title: "Bluetooth"; Sw { on: !!ccPop.adapter && ccPop.adapter.enabled; onToggled: if (ccPop.adapter) ccPop.adapter.enabled = !ccPop.adapter.enabled } }
                    Sub { text: "My devices" }
                    Repeater {
                        model: ccPop.adapter ? ccPop.adapter.devices : null
                        PRow { required property var modelData; visible: modelData.paired; height: visible ? implicitHeight : 0
                            title: modelData.name; meta: modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "connected") : "not connected"
                            onClicked: modelData.connected = !modelData.connected }
                    }
                    Rule {}
                    PRow { title: "Bluetooth Settings…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center bluetooth") } }
                }
                // sound
                Column { id: pgSound; width: viewport.width
                    PageHead { title: "Sound" }
                    Ctl { label: "Volume"; value: ccPop.sink ? ccPop.sink.audio.volume : 0; onMoved: v => { if (ccPop.sink) ccPop.sink.audio.volume = v } }
                    Rule {}
                    Sub { text: "Output" }
                    Repeater {
                        model: Pipewire.nodes
                        PRow { required property var modelData; visible: modelData.isSink && !modelData.isStream && modelData.audio !== null; height: visible ? implicitHeight : 0
                            title: modelData.description || modelData.name; meta: modelData === ccPop.sink ? "selected" : ""
                            onClicked: Pipewire.preferredDefaultAudioSink = modelData }
                    }
                    Rule {}
                    Sub { text: "Input" }
                    Repeater {
                        model: Pipewire.nodes
                        PRow { required property var modelData; visible: !modelData.isSink && !modelData.isStream && modelData.audio !== null; height: visible ? implicitHeight : 0
                            title: modelData.description || modelData.name; meta: modelData === ccPop.source ? "selected" : ""
                            onClicked: Pipewire.preferredDefaultAudioSource = modelData }
                    }
                    Rule {}
                    PRow { title: "Sound Settings…"; onClicked: { Ui.pop = ""; Ui.launch("gnome-control-center sound") } }
                }
            }
        }
        function pageHeight() {
            return Ui.ccPage === "main" ? pgMain.implicitHeight : Ui.ccPage === "wifi" ? pgWifi.implicitHeight : Ui.ccPage === "bt" ? pgBt.implicitHeight : pgSound.implicitHeight
        }
    }
}
