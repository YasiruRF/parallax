import QtQuick

// Slider: 4px track, red fill, 14px knob. `readOnly` draws the thin battery variant.
Item {
    id: s
    property real value: 0.5
    property bool readOnly: false
    signal moved(real v)
    width: parent ? parent.width : 200
    height: readOnly ? 12 : 20
    Rectangle { x: 0; width: parent.width; height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: Theme.hairlineStrong }
    Rectangle { x: 0; width: parent.width * s.value; height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent }
    Rectangle {
        visible: !s.readOnly
        x: s.width * s.value - 7; width: 14; height: 14; radius: 7; anchors.verticalCenter: parent.verticalCenter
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
