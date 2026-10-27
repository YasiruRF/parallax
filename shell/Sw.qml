import QtQuick

// 38x22 switch; knob travels 16px.
Rectangle {
    id: s
    property bool on: false
    signal toggled()
    width: 38; height: 22; radius: 11
    color: on ? Theme.accent : Theme.raise
    border.width: on ? 0 : 1
    border.color: Theme.hairlineStrong
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Rectangle {
        y: 2; width: 18; height: 18; radius: 9; color: Theme.offwhite
        x: s.on ? 18 : 2
        Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    }
    MouseArea { anchors.fill: parent; onClicked: s.toggled() }
}
