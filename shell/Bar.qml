import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

// Three floating pills, 22px tall, 6px from the top: logo (left), bell + clock + to-do (centre), status (right).
Scope {
    id: bar

    SystemClock { id: clock; precision: SystemClock.Minutes }

    component PillWindow: PanelWindow {
        id: w
        default property alias content: pill.data
        property alias pillWidth: pill.width
        color: "transparent"
        implicitHeight: 22
        implicitWidth: pill.width
        WlrLayershell.namespace: "parallax-bar"
        WlrLayershell.layer: WlrLayer.Top
        Glass {
            id: pill
            height: 22
            radius: 11
            fill: Theme.barBg
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData
            readonly property string sn: modelData.name

            function trigger(name, item) {
                const p = item.mapToGlobal(item.width / 2, 0)
                Ui.openPop(name, sn, p.x)
            }

            // left: logo menu
            PillWindow {
                screen: perScreen.modelData
                anchors { top: true; left: true }
                margins { top: 6; left: 8 }
                pillWidth: logoItem.width + 6
                BarItem {
                    id: logoItem
                    x: 3; y: 2
                    active: Ui.pop === "logo" && Ui.popScreen === perScreen.sn
                    pad: 8
                    Image {
                        source: Qt.resolvedUrl("../assets/logo/" + (logoItem.hovered || logoItem.active ? "mark-white" : "mark") + ".svg")
                        sourceSize.height: 60
                        height: 15
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }
                    onClicked: perScreen.trigger("logo", logoItem)
                }
            }

            // centre: bell, clock, to-do. Bell and to-do are the same width so the clock text is exactly centred.
            PillWindow {
                screen: perScreen.modelData
                anchors { top: true }
                margins { top: 6 }
                exclusiveZone: 34
                pillWidth: bell.width + clockItem.width + todoBtn.width + 6 + 4
                BarItem {
                    id: bell
                    x: 3; y: 2; width: 30; pad: 0
                    Glyph { name: Ui.dnd ? "bell-off" : "bell"; color: bell.fg; size: 15 }
                    onClicked: Ui.dnd = !Ui.dnd
                }
                BarItem {
                    id: clockItem
                    x: bell.x + bell.width + 2; y: 2
                    active: Ui.pop === "nc" && Ui.popScreen === perScreen.sn
                    Label { text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm"); color: clockItem.fg }
                    onClicked: perScreen.trigger("nc", clockItem)
                }
                BarItem {
                    id: todoBtn
                    x: clockItem.x + clockItem.width + 2; y: 2; width: 30; pad: 0
                    active: Ui.pop === "todo" && Ui.popScreen === perScreen.sn
                    Glyph { name: "todo"; color: todoBtn.fg; size: 14 }
                    onClicked: perScreen.trigger("todo", todoBtn)
                }
            }

            // right: desktops, search, battery, control center
            PillWindow {
                screen: perScreen.modelData
                anchors { top: true; right: true }
                margins { top: 6; right: 8 }
                pillWidth: dots.width + search.width + battery.width + cc.width + 3 * 2 + 6
                Row {
                    id: dots
                    x: 3; y: 0; height: 22
                    leftPadding: 8; rightPadding: 8; spacing: 6
                    Repeater {
                        model: 4
                        Item {
                            id: dot
                            required property int index
                            readonly property bool on: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === index + 1
                            width: 6; height: 22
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
                                anchors { fill: parent; leftMargin: -4; rightMargin: -4 }
                                hoverEnabled: true
                                onClicked: Ui.gotoWorkspace(dot.index + 1)
                            }
                        }
                    }
                }
                BarItem {
                    id: search
                    x: dots.x + dots.width + 2; y: 2; pad: 8
                    Glyph { name: "search"; color: search.fg; size: 15 }
                    onClicked: Ui.launcher = Ui.launcher === "spotlight" ? "" : "spotlight"
                }
                BarItem {
                    id: battery
                    x: search.x + search.width + 2; y: 2
                    active: Ui.pop === "bat" && Ui.popScreen === perScreen.sn
                    visible: UPower.displayDevice.isLaptopBattery
                    width: visible ? implicitWidth : 0
                    BatteryGlyph { fg: battery.fg }
                    onClicked: perScreen.trigger("bat", battery)
                }
                BarItem {
                    id: cc
                    x: battery.x + battery.width + 2; y: 2
                    active: Ui.pop === "cc" && Ui.popScreen === perScreen.sn
                    Glyph { name: "sliders"; color: cc.fg; size: 15 }
                    onClicked: perScreen.trigger("cc", cc)
                }
            }
        }
    }
}
