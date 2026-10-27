import QtQuick

// Dock tooltip (.app .tip): 12px label, padding 5/11, radius 10, small shadow; rises 6px as it fades in.
// It keeps its size while the icon magnifies (`inv` counter-scales it).
Rectangle {
    id: t
    property string text
    property bool shown: false
    property real inv: 1
    color: Theme.tipBg
    border.width: 1; border.color: Theme.hairline
    radius: 10
    width: label.implicitWidth + 22
    height: label.implicitHeight + 10
    anchors.horizontalCenter: parent.horizontalCenter
    y: -height - 12 + (shown ? 0 : 6)
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: inv
    transformOrigin: Item.Bottom
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Behavior on y { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Shadow { small: true; radius: 10 }
    Label { id: label; anchors.centerIn: parent; text: t.text; font.pixelSize: 12 }
}
