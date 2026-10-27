import QtQuick
import Quickshell

// One dock app (.app): the recoloured MacTahoe icon (Parallax icon theme) at 52px, .92 while pressed. The icon is its own
// squircle, so there is no tile behind it; an app the theme has no icon for gets the letter tile (raise, hairline, radius 14).
// Its scale is a spring chasing the size the pointer asks for (gaussian falloff by distance); the spring loop only runs
// while something is still moving. Running apps get a 4px dot 7px below the tile (dimmed when minimised).
Item {
    id: it
    property string label
    property string icon               // icon-theme name; empty or missing = the app's initial on a tile
    readonly property string iconSrc: icon !== "" ? Quickshell.iconPath(icon, true) : ""
    property var ids: []               // Wayland app ids this icon stands for (lowercase)
    property bool running: false
    property bool minimized: false
    property real target: 1
    property real s: 1
    property real v: 0
    property bool hot: false
    readonly property bool isDockItem: true
    readonly property bool hovered: tp.containsMouse
    signal activated()
    signal launchNew()
    signal menuRequested()             // right-click: Dock.qml opens DockMenu.qml above this icon

    width: 52; height: 52
    transformOrigin: Item.Bottom
    scale: s

    FrameAnimation {
        running: Math.abs(it.s - it.target) > 0.0008 || Math.abs(it.v) > 0.004
        onTriggered: {
            const dt = Math.min(frameTime, 0.032)
            it.v += (-320 * (it.s - it.target) - 26 * it.v) * dt
            it.s += it.v * dt
            if (Math.abs(it.s - it.target) <= 0.0008 && Math.abs(it.v) <= 0.004) { it.s = it.target; it.v = 0 }
        }
    }

    // launch feedback (motion.js bounce): up fast, back with a restrained spring
    function bounce() { bounceAnim.restart() }
    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: tile; property: "y"; to: -22; duration: 300; easing.type: Easing.OutQuad }
        NumberAnimation { target: tile; property: "y"; to: 0; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
    }

    Item {
        id: tile
        width: 52; height: 52
        scale: tp.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        // magnified up to 1.75x, so the SVG is rasterised at 4x
        Image { visible: it.iconSrc !== ""; anchors.fill: parent; source: it.iconSrc; sourceSize: Qt.size(208, 208); smooth: true; mipmap: true; asynchronous: true }
        Rectangle {
            visible: it.iconSrc === ""
            anchors.fill: parent; radius: Theme.radiusTile
            color: it.hovered ? Theme.hoverBg : Theme.raise
            border.width: 1; border.color: it.hovered ? "transparent" : Theme.hairline
            Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
            Text { renderType: Text.NativeRendering; anchors.centerIn: parent; text: it.label.charAt(0).toUpperCase(); color: it.hovered ? Theme.hoverFg : Theme.offwhite
                font.family: Theme.fontDisplay; font.weight: Font.ExtraBold; font.pixelSize: 22 }
        }
        MouseArea { id: tp; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: m => m.button === Qt.RightButton ? it.menuRequested() : m.button === Qt.MiddleButton ? it.launchNew() : it.activated() }
    }

    // running dot
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 3 }
        width: 4; height: 4; radius: 2; color: Theme.offwhite
        scale: it.running ? 1 : 0
        opacity: it.running ? (it.minimized ? 0.45 : 1) : 0
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    }
}
