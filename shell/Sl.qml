import QtQuick

// .sl: 4px track (strong hairline), red fill, 14px knob. `readOnly` is the thin battery variant (12px, no knob).
Item {
    id: s
    property real value: 0.5
    property bool readOnly: false
    signal moved(real v)
    width: parent ? parent.width : 200
    height: readOnly ? 12 : 20
    Rectangle { y: s.readOnly ? 4 : 8; width: parent.width; height: 4; radius: 2; color: Theme.hairlineStrong
        Rectangle { width: parent.width * Math.max(0, Math.min(1, s.value)); height: 4; radius: 2; color: Theme.accent } }
    Rectangle {
        visible: !s.readOnly
        x: s.width * Math.max(0, Math.min(1, s.value)) - 7; y: 3; width: 14; height: 14; radius: 7
        color: Theme.offwhite
    }
    MouseArea {
        anchors.fill: parent
        enabled: !s.readOnly
        function set(mx) { s.moved(Math.max(0, Math.min(1, mx / s.width))) }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x) }
    }
}
