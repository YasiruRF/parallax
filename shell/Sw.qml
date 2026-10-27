import QtQuick

// .sw: 38x22, knob 18 travels 16px. Off: raise + strong hairline; on: accent. In a hovered row the ring turns light.
Rectangle {
    id: s
    property bool on: false
    property bool hot: false
    signal toggled()
    width: 38; height: 22; radius: 11
    color: on ? Theme.accent : Theme.raise
    border.width: on && !hot ? 0 : 1
    border.color: hot ? Theme.hoverFg : Theme.hairlineStrong
    Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Rectangle {
        y: 2; width: 18; height: 18; radius: 9; color: Theme.offwhite
        x: s.on ? 18 : 2
        Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    }
    MouseArea { anchors.fill: parent; onClicked: s.toggled() }
}
