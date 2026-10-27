import QtQuick
import QtQuick.Effects

// A stroke icon from icons/*.svg, rendered at 4x and recoloured, so edges stay smooth at any zoom.
Item {
    id: g
    property string name
    property color color: Theme.offwhite
    property real size: 15
    width: size
    height: size

    Image {
        id: img
        anchors.fill: parent
        source: g.name ? Qt.resolvedUrl("icons/" + g.name + ".svg") : ""
        sourceSize: Qt.size(g.size * 4, g.size * 4)
        smooth: true
        mipmap: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        colorization: 1.0
        colorizationColor: g.color
        Behavior on colorizationColor { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    }
}
