pragma Singleton
import QtQuick

// Design tokens. Mirrors preview/tokens.css and theme/colors/ParallaxDark.colors: change all three together.
QtObject {
    readonly property color ink: "#0b0b0c"
    readonly property color surface: "#111113"
    readonly property color raise: "#19191b"
    readonly property color footer: "#151517"
    readonly property color offwhite: "#ecece9"
    readonly property color mute: "#8d8d92"
    readonly property color accent: "#c1121f"
    readonly property color accentText: "#ef4a4a"
    readonly property color textOnAccent: "#f4f1ee"
    readonly property color hairline: Qt.rgba(1, 1, 1, 0.12)
    readonly property color hairlineStrong: Qt.rgba(1, 1, 1, 0.28)
    readonly property color hoverBg: accent
    readonly property color hoverFg: textOnAccent

    readonly property color barBg: Qt.rgba(11 / 255, 11 / 255, 12 / 255, 0.88)
    readonly property color menuBg: Qt.rgba(17 / 255, 17 / 255, 19 / 255, 0.86)
    readonly property color popBg: Qt.rgba(17 / 255, 17 / 255, 19 / 255, 0.82)
    readonly property color dockBg: Qt.rgba(11 / 255, 11 / 255, 12 / 255, 0.86)
    readonly property color scrim: Qt.rgba(11 / 255, 11 / 255, 12 / 255, 0.72)

    readonly property int radiusWindow: 18
    readonly property int radiusDock: 22
    readonly property int radiusTile: 14

    // motion: fast .2s, base .4s, slow .6s; one decelerating curve and one for leaving
    readonly property int fast: 200
    readonly property int base: 400
    readonly property int slow: 600
    readonly property var ease: [0.22, 0.8, 0.2, 1, 1, 1]
    readonly property var easeIo: [0.4, 0, 0.2, 1, 1, 1]

    readonly property string fontUi: "Geist"
    readonly property string fontMono: "Geist Mono"
    readonly property string fontDisplay: "Barlow Condensed"
}
