import QtQuick

// A stroke icon (icons/*.svg via Icons.qml) drawn in its colour by QtSvg: one cached texture per colour, no shader.
// A colour change cross-fades over --t-fast, like the preview's stroke transition.
Item {
    id: g
    property string name
    property color color: Theme.offwhite
    property real size: 15
    property real stroke: 1.6
    width: size
    height: size

    property string cur: ""
    property string prev: ""
    function src() {
        const c = g.color
        return Icons.url(name, "rgb(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + ")", stroke, c.a.toFixed(3))
    }
    onColorChanged: { prev = cur; cur = src(); fade.restart() }
    onNameChanged: { prev = ""; cur = src() }
    Component.onCompleted: cur = src()

    Image { id: old; anchors.fill: parent; source: g.prev; sourceSize: Qt.size(g.size * 2, g.size * 2); smooth: true; visible: opacity > 0 }
    Image { id: now; anchors.fill: parent; source: g.cur; sourceSize: Qt.size(g.size * 2, g.size * 2); smooth: true }
    NumberAnimation { id: fade; target: old; property: "opacity"; from: 1; to: 0; duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
}
