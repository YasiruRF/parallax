import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// A popover (.pop) or the logo menu (.menu): its own surface, sized to the card plus its shadow, input masked to the card.
// Motion as in the preview: in = opacity over --t-fast and translateY(-8px) scale(.96) -> none on --spring over --t-slow;
// out = opacity over --t-fast and the transform back on --ease over --t-base.
// Clicking anywhere outside (except the bar, so another bar item opens with one click) or pressing Escape closes it.
PanelWindow {
    id: w
    required property string name
    property var barWindow
    property int popWidth: 300
    property string align: "left"          // left | center | right
    property int pad: 8                    // .pop 8, .menu 6
    property int cardRadius: 16            // .pop 16, .menu 18
    property color fill: Theme.popBg
    property bool smallShadow: false       // .menu uses --shadow-small, .pop --shadow-window
    property real originX: -1             // transform-origin x in the card (default: centre, like .pop)
    default property alias content: col.data
    readonly property bool shown: Ui.pop === name && Ui.popScreen === screen.name

    readonly property int sp: smallShadow ? 36 : 90             // shadow reach left/right
    readonly property int sb: smallShadow ? 44 : 114            // shadow reach below
    anchors { top: true; left: align === "left"; right: align === "right" }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: popWidth + (align === "center" ? sp * 2 : 8 + sp)
    implicitHeight: 36 + card.height + sb
    color: "transparent"
    visible: shown || k > 0.001 || card.opacity > 0.001
    mask: Region { item: card }
    WlrLayershell.namespace: "parallax-pop"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // k: 0 closed .. 1 open (drives the transform). Opening follows the spring from wherever k is now.
    property real k: 0
    property real u: 0
    property real k0: 0
    onUChanged: if (opening.running) k = k0 + (1 - k0) * Theme.spring(u)
    NumberAnimation { id: opening; target: w; property: "u"; from: 0; to: 1; duration: Theme.slow }
    NumberAnimation { id: closing; target: w; property: "k"; to: 0; duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
    onShownChanged: {
        if (shown) { closing.stop(); k0 = k; opening.restart(); card.forceActiveFocus() }
        else { opening.stop(); closing.restart() }
    }

    HyprlandFocusGrab {
        active: w.shown
        windows: w.barWindow ? [w, w.barWindow] : [w]
        onCleared: if (Ui.pop === w.name) Ui.pop = ""
    }

    Glass {
        id: card
        x: w.align === "left" ? 8 : w.align === "right" ? w.width - w.popWidth - 8 : w.sp
        y: 36
        width: w.popWidth
        height: col.implicitHeight + w.pad * 2
        radius: w.cardRadius
        fill: w.fill
        opacity: w.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        transform: [
            Scale { origin.x: w.originX >= 0 ? w.originX : card.width / 2; origin.y: w.originX >= 0 ? 0 : card.height / 2; xScale: 0.96 + 0.04 * w.k; yScale: xScale },
            Translate { y: -8 * (1 - w.k) }
        ]
        Shadow { small: w.smallShadow; radius: w.cardRadius }

        focus: true
        Keys.onEscapePressed: Ui.pop = ""

        Column {
            id: col
            x: w.pad; y: w.pad
            width: parent.width - w.pad * 2
        }
    }
}
