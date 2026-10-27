import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

// Three floating pills, 22px tall, 6px from the top: logo (left), bell + clock + to-do (centre), status (right).
// All three live in ONE transparent surface per screen, so they always share the same line; input is masked to the pills
// and the compositor only blurs the pills (ignore_alpha). The popovers for this screen are created here too.
Scope {
    id: bar

    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Pill: Glass {
        height: 22
        radius: 11
        y: 6
        fill: Theme.barBg
        Shadow { small: true; radius: 11 }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData
            readonly property string sn: modelData.name

            PanelWindow {
                id: barWin
                screen: perScreen.modelData
                anchors { top: true; left: true; right: true }
                implicitHeight: 72             // 34 for the bar + room for the pills' shadow (input is masked to the pills)
                exclusiveZone: 34
                color: "transparent"
                WlrLayershell.namespace: "parallax-bar"
                WlrLayershell.layer: WlrLayer.Top
                mask: Region {
                    Region { item: left }
                    Region { item: centre }
                    Region { item: right }
                }

                // left: logo menu
                Pill {
                    id: left
                    x: 8
                    width: logoItem.width + 6
                    BarItem {
                        id: logoItem
                        x: 3; y: 2
                        active: Ui.pop === "logo" && Ui.popScreen === perScreen.sn
                        pad: 8
                        Image {
                            source: Qt.resolvedUrl("assets/logo/" + (logoItem.hovered || logoItem.active ? "mark-white" : "mark") + ".svg")
                            sourceSize.height: 30
                            height: 15
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        onClicked: Ui.openPop("logo", perScreen.sn)
                    }
                }

                // centre: bell, clock, to-do. Bell and to-do are the same width so the clock text is exactly centred.
                Pill {
                    id: centre
                    x: Math.round((barWin.width - width) / 2)
                    width: cRow.width + 6
                    Row {
                        id: cRow
                        x: 3; y: 2; spacing: 2
                        BarItem {
                            id: bell
                            width: 30; pad: 0
                            // #bellBtn: bell and bell-off cross-fade (.7 scale); a new notification rings the bell
                            Item {
                                width: 15; height: 15
                                Glyph { anchors.fill: parent; name: "bell"; color: bell.fg; size: 15; opacity: Ui.dnd ? 0 : 1; scale: Ui.dnd ? 0.7 : 1
                                    transformOrigin: Item.Top
                                    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                    SequentialAnimation on rotation {
                                        id: ring; running: false
                                        NumberAnimation { to: 14; duration: 120 } NumberAnimation { to: -11; duration: 120 } NumberAnimation { to: 7; duration: 120 }
                                        NumberAnimation { to: -3; duration: 120 } NumberAnimation { to: 0; duration: 120 }
                                    }
                                    Connections { target: Notifs; function onArrived() { ring.restart() } }
                                }
                                Glyph { anchors.fill: parent; name: "bell-off"; color: bell.fg; size: 15; opacity: Ui.dnd ? 1 : 0; scale: Ui.dnd ? 1 : 0.7
                                    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                }
                            }
                            onClicked: Ui.dnd = !Ui.dnd
                        }
                        BarItem {
                            id: clockItem
                            active: Ui.pop === "nc" && Ui.popScreen === perScreen.sn
                            Label { text: Qt.formatDateTime(clock.date, "ddd d MMM HH:mm"); color: clockItem.fg }
                            onClicked: Ui.openPop("nc", perScreen.sn)
                        }
                        BarItem {
                            id: todoBtn
                            width: 30; pad: 0
                            active: Ui.pop === "todo" && Ui.popScreen === perScreen.sn
                            Glyph { name: "todo"; color: todoBtn.fg; size: 14 }
                            onClicked: Ui.openPop("todo", perScreen.sn)
                        }
                    }
                }

                // right: desktops, search, battery, control center
                Pill {
                    id: right
                    x: barWin.width - width - 8
                    width: rRow.width + 6
                    Row {
                        id: rRow
                        x: 3; y: 2; spacing: 2
                        Row {
                            id: dots
                            height: 18
                            leftPadding: 8; rightPadding: 8; spacing: 6
                            Repeater {
                                model: 4
                                Item {
                                    id: dot
                                    required property int index
                                    readonly property bool on: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === index + 1
                                    width: 6; height: 18
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 6; height: 6; radius: 3
                                        scale: dm.containsMouse ? 1.25 : 1
                                        color: dm.containsMouse ? Theme.hoverBg : dot.on ? Theme.accent : Theme.mute
                                        opacity: dm.containsMouse || dot.on ? 1 : 0.6
                                        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
                                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                                    }
                                    MouseArea {
                                        id: dm
                                        anchors { fill: parent; leftMargin: -3; rightMargin: -3 }
                                        hoverEnabled: true
                                        onClicked: Ui.gotoWorkspace(dot.index + 1)
                                    }
                                }
                            }
                        }
                        BarItem {
                            id: search
                            pad: 8
                            Glyph { name: "search"; color: search.fg; size: 15 }
                            onClicked: Ui.launcher = Ui.launcher === "spotlight" ? "" : "spotlight"
                        }
                        BarItem {
                            id: battery
                            active: Ui.pop === "bat" && Ui.popScreen === perScreen.sn
                            visible: UPower.displayDevice.isLaptopBattery
                            BatteryGlyph { fg: battery.fg }
                            onClicked: Ui.openPop("bat", perScreen.sn)
                        }
                        BarItem {
                            id: cc
                            active: Ui.pop === "cc" && Ui.popScreen === perScreen.sn
                            Glyph { name: "sliders"; color: cc.fg; size: 15 }
                            onClicked: Ui.openPop("cc", perScreen.sn)
                        }
                    }
                }
            }

            Popovers { screen: perScreen.modelData; barWindow: barWin }
        }
    }
}
