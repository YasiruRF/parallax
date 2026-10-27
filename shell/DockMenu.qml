import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Right-click menu of a dock icon, in the logo menu's style (.menu: padding 6, radius 18, rows 5px 10px radius 10, small
// shadow). It opens above the icon: the app's open windows (click to bring one forward), then New Window and Quit.
// Trash: Open and Empty Trash. Clicking anywhere else or pressing Escape closes it.
PanelWindow {
    id: w
    required property var owner                    // Dock.qml: menuItem (the DockItem), menuDef, menuScreen, menuX
    readonly property var item: owner.menuItem
    readonly property var def: owner.menuDef || ({})
    readonly property var wins: item && item.wins ? item.wins : []
    readonly property bool shown: item !== null
    readonly property var entry: def.entry || null
    readonly property bool canLaunch: def.kind === "app" && (!!def.cmd || !!entry)

    readonly property int cardW: 248
    readonly property int sp: 36                   // small shadow reach left/right/above
    readonly property int sb: 44                   // and below
    screen: owner.menuScreen || Quickshell.screens[0]
    anchors { bottom: true; left: true }
    // the card's bottom edge sits 10px above the dock pill (dock: 10px margin + 68px pill)
    margins { bottom: 10 + 68 + 10 - sb; left: Math.max(0, Math.min((screen ? screen.width : 1920) - implicitWidth, owner.menuX - cardW / 2 - sp)) }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardW + sp * 2
    implicitHeight: sp + card.height + sb
    color: "transparent"
    visible: shown || card.opacity > 0.001
    mask: Region { item: card }
    WlrLayershell.namespace: "parallax-pop"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function close() { owner.menuItem = null }
    function act(f) { close(); f() }

    HyprlandFocusGrab {
        active: w.shown
        windows: [w]
        onCleared: w.close()
    }

    component MenuItem: Hit {
        id: mi
        property string title
        property string hint
        width: parent ? parent.width : w.cardW - 12
        height: 27
        radius: 10
        Label { x: 10; width: parent.width - 20 - hintL.implicitWidth - 8; anchors.verticalCenter: parent.verticalCenter; text: mi.title; color: mi.fg; elide: Text.ElideRight }
        Label { id: hintL; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: mi.hint; mono: true; font.pixelSize: 11; color: mi.hovered ? Theme.hoverFg : Theme.mute }
    }

    Glass {
        id: card
        x: w.sp; y: w.sp
        width: w.cardW
        height: col.implicitHeight + 12
        radius: 18
        fill: Theme.menuBg
        opacity: w.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        // grows up out of the icon: scale .96 -> 1 and 8px of travel, like the popovers but from below
        transform: [
            Scale { origin.x: card.width / 2; origin.y: card.height; xScale: w.shown ? 1 : 0.96; yScale: xScale
                Behavior on xScale { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } } },
            Translate { y: w.shown ? 0 : 8
                Behavior on y { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } } }
        ]
        Shadow { small: true; radius: 18 }

        focus: w.shown
        Keys.onEscapePressed: w.close()

        Column {
            id: col
            x: 6; y: 6
            width: parent.width - 12

            Sub { visible: w.wins.length > 0; text: w.item ? w.item.label : "" }
            Repeater {
                model: w.shown ? w.wins : []
                MenuItem {
                    required property var modelData
                    title: modelData.title || (w.item ? w.item.label : "")
                    hint: Ui.minimized(modelData) ? "Minimised" : Ui.hidden(modelData) ? "Hidden" : ""
                    onClicked: { const t = modelData; w.act(() => Ui.focusWindow(t)) }
                }
            }
            Rule { visible: w.wins.length > 0; inset: 8 }

            MenuItem { visible: w.def.kind === "launchpad"; title: "Open Launchpad"; hint: "Super+A"
                onClicked: w.act(() => Ui.launcher = "launchpad") }
            MenuItem { visible: w.def.kind === "trash"; title: "Open"
                onClicked: w.act(() => Ui.launch("nautilus trash:///")) }
            MenuItem { visible: w.def.kind === "trash"; title: "Empty Trash"
                onClicked: w.act(() => Ui.exec("gio trash --empty")) }
            MenuItem {
                visible: w.canLaunch
                title: w.wins.length > 0 ? "New Window" : "Open"
                onClicked: {
                    const d = w.def, it = w.item
                    w.act(() => { if (it) it.bounce(); if (d.cmd) Ui.launch(d.cmd); else Ui.launchEntry(d.entry) })
                }
            }
            MenuItem {
                visible: w.def.kind === "app" && w.wins.length > 0
                title: "Quit"
                hint: w.wins.length > 1 ? w.wins.length + " windows" : ""
                onClicked: {
                    const list = w.wins.slice()
                    w.act(() => list.forEach(t => Ui.hypr('hl.dsp.window.close({ window = "address:0x' + Ui.bare(t) + '" })')))
                }
            }
        }
    }
}
