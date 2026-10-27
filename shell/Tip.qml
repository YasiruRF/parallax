import QtQuick

// Dock tooltip: keeps its size while the icon magnifies (`inv` counter-scales it).
Glass {
    id: t
    property string text
    property bool shown: false
    property real inv: 1
    fill: Qt.rgba(17 / 255, 17 / 255, 19 / 255, 0.95)
    radius: 10
    width: label.implicitWidth + 22
    height: 26
    anchors.horizontalCenter: parent.horizontalCenter
    y: -height - 12 + (shown ? 0 : 6)
    opacity: shown ? 1 : 0
    scale: inv
    transformOrigin: Item.Bottom
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Behavior on y { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Label { id: label; anchors.centerIn: parent; text: t.text; font.pixelSize: 12 }
}
