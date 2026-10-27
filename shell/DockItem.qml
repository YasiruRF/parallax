import QtQuick
import Quickshell

// One dock icon. Its scale is a spring chasing the size the pointer asks for (gaussian falloff by distance);
// the spring loop only runs while something is still moving.
Item {
    id: it
    property string label
    property string glyph              // stroke icon name (pinned apps follow the design)
    property string themeIcon          // icon-theme name (other running apps)
    property var ids: []               // Wayland app ids this icon stands for (lowercase)
    property bool running: false
    property bool minimized: false
    property real target: 1
    property real s: 1
    property real v: 0
    property bool hot: false
    readonly property bool isDockItem: true
    signal activated()
    signal rectChanged2()

    width: 52; height: 52
    transformOrigin: Item.Bottom
    scale: s
    onXChanged: rectChanged2()
    onWidthChanged: rectChanged2()

    FrameAnimation {
        running: Math.abs(it.s - it.target) > 0.0008 || Math.abs(it.v) > 0.004
        onTriggered: {
            const dt = Math.min(frameTime, 0.032)
            it.v += (-320 * (it.s - it.target) - 26 * it.v) * dt
            it.s += it.v * dt
            if (Math.abs(it.s - it.target) <= 0.0008 && Math.abs(it.v) <= 0.004) { it.s = it.target; it.v = 0 }
        }
    }

    // launch feedback: up fast, back with a restrained spring
    function bounce() { bounceAnim.restart() }
    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: tile; property: "y"; to: -22; duration: 300; easing.type: Easing.OutQuad }
        NumberAnimation { target: tile; property: "y"; to: 0; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
    }

    Hit {
        id: tile
        width: 52; height: 52
        radius: Theme.radiusTile
        idle: Theme.raise
        scale: tp.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        border.width: hovered ? 0 : 1
        border.color: Theme.hairline
        onClicked: it.activated()
        Glyph { anchors.centerIn: parent; visible: it.glyph !== ""; name: it.glyph; size: 28; color: tile.fg }
        Image {
            anchors.centerIn: parent; visible: it.glyph === ""
            width: 34; height: 34; sourceSize: Qt.size(136, 136); smooth: true; mipmap: true
            source: it.themeIcon !== "" ? Quickshell.iconPath(it.themeIcon, "application-x-executable") : ""
        }
        MouseArea { id: tp; anchors.fill: parent; acceptedButtons: Qt.NoButton }
    }

    // running dot
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 3 }
        width: 4; height: 4; radius: 2; color: Theme.offwhite
        scale: it.running ? 1 : 0
        opacity: it.running ? (it.minimized ? 0.45 : 1) : 0
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }
}
