import QtQuick

// .ring: 26px round toggle with a 14px glyph (stroke 1.7); red when on, light-on-red inside a hovered row.
Rectangle {
    id: r
    property bool on: false
    property string icon
    property bool hot: false
    signal toggled()
    width: 26; height: 26; radius: 13
    color: on ? (hot ? Qt.rgba(1, 1, 1, 0.25) : Theme.accent) : Theme.raise
    border.width: on ? 0 : 1
    border.color: Theme.hairline
    Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Glyph { anchors.centerIn: parent; name: r.icon; size: 14; stroke: 1.7; color: Theme.offwhite }
    MouseArea { anchors.fill: parent; onClicked: r.toggled() }
}
