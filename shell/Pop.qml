import QtQuick

// A popover: glass card that fades and scales in from its trigger with a restrained spring, and leaves on a plain ease.
Glass {
    id: p
    required property string name
    property int popWidth: 300
    property string align: "left"      // left | center | right
    property real originX: 20          // transform origin, in this card's coordinates
    property int hostWidth: 1920
    default property alias content: col.data
    readonly property bool shown: Ui.pop === name

    width: popWidth
    height: col.implicitHeight + 16
    radius: 16
    y: 36
    x: align === "left" ? 8 : align === "right" ? hostWidth - popWidth - 8 : (hostWidth - popWidth) / 2
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.96
    visible: opacity > 0.001
    transformOrigin: Item.Top
    transform: Translate { y: p.shown ? 0 : -8; Behavior on y { NumberAnimation { duration: p.shown ? Theme.slow : Theme.base; easing.type: p.shown ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.2; easing.bezierCurve: Theme.ease } } }

    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Behavior on scale { NumberAnimation { duration: p.shown ? Theme.slow : Theme.base; easing.type: p.shown ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.2; easing.bezierCurve: Theme.ease } }

    Column {
        id: col
        x: 8; y: 8
        width: parent.width - 16
    }
}
