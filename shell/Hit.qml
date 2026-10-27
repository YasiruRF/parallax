import QtQuick

// The one hover/selection language: a red fill with light text. `active` holds the red while a popover is open.
Rectangle {
    id: h
    property bool active: false
    property alias hovered: area.containsMouse
    property color idle: "transparent"
    property color fg: hovered || active ? Theme.hoverFg : Theme.offwhite
    signal clicked(var mouse)
    signal wheel(var wheel)
    color: hovered || active ? Theme.hoverBg : idle
    Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => h.clicked(m)
        onWheel: w => h.wheel(w)
    }
}
