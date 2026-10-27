import QtQuick
import Quickshell.Services.UPower

// "87%" plus a 22x11 outline battery, sharing one centre line (design: text and glyph are the same height).
Row {
    property color fg: Theme.offwhite
    readonly property real pct: UPower.displayDevice.percentage   // 0..1
    spacing: 5
    Label { text: Math.round(parent.pct * 100) + "%"; color: parent.fg; font.pixelSize: 12; font.features: { "tnum": 1 } }
    Item {
        width: 22; height: 11
        anchors.verticalCenter: parent.verticalCenter
        Rectangle { x: 0.75; y: 0.75; width: 19; height: 9.5; radius: 3.2; color: "transparent"; border.width: 1.2; border.color: fg; opacity: 0.95 }
        Rectangle { x: 20.6; y: 3.6; width: 1.4; height: 3.8; radius: 0.7; color: fg; opacity: 0.95 }
        Rectangle { x: 2.4; y: 2.4; width: 13.2 * parent.parent.pct; height: 6.2; radius: 1.8; color: fg }
    }
}
