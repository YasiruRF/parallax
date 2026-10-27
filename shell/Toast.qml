import QtQuick
import Quickshell
import Quickshell.Wayland

// Incoming notification banner (#toast): 330px card 40px from the top, 12px from the right.
// It slides in from 380px on --spring over --t-slow and leaves on --ease over --t-base. Click to dismiss.
Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: w
            required property var modelData
            screen: modelData
            anchors { top: true; right: true }
            implicitWidth: 330 + 12 + 36
            implicitHeight: 40 + card.height + 44
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: card }
            visible: Notifs.toast !== null || k > 0.001
            WlrLayershell.namespace: "parallax-pop"
            WlrLayershell.layer: WlrLayer.Overlay
            property var cur: null
            readonly property bool shown: Notifs.toast !== null

            property real k: 0
            property real u: 0
            property real k0: 0
            onUChanged: if (opening.running) k = k0 + (1 - k0) * Theme.spring(u)
            NumberAnimation { id: opening; target: w; property: "u"; from: 0; to: 1; duration: Theme.slow }
            NumberAnimation { id: closing; target: w; property: "k"; to: 0; duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
            onShownChanged: {
                if (shown) { w.cur = Notifs.toast; closing.stop(); k0 = k; opening.restart() }
                else { opening.stop(); closing.restart() }
            }
            Connections { target: Notifs; function onToastChanged() { if (Notifs.toast) w.cur = Notifs.toast } }

            Glass {
                id: card
                x: 36; y: 40
                width: 330; height: body.implicitHeight + 24
                radius: 14; fill: Theme.menuBg
                transform: Translate { x: 380 * (1 - w.k) }
                Shadow { small: true; radius: 14 }
                MouseArea { anchors.fill: parent; onClicked: Notifs.toast = null }
                Column {
                    id: body
                    x: 14; y: 12; width: parent.width - 28
                    Label { text: w.cur ? w.cur.app || "Notification" : ""; mono: true; caps: true; color: Theme.accentText; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Item { width: 1; height: 4 }
                    Text {
                        renderType: Text.NativeRendering
                        width: parent.width; wrapMode: Text.Wrap; textFormat: Text.StyledText
                        color: Theme.offwhite; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; font.variableAxes: ({ "wght": Font.DemiBold })
                        lineHeightMode: Text.FixedHeight; lineHeight: 17
                        text: w.cur ? w.cur.summary.replace(/&/g, "&amp;").replace(/</g, "&lt;") + " <font color=\"" + Theme.mute + "\"><span style=\"font-weight:500\">· just now</span></font>" : ""
                    }
                    Label { width: parent.width; visible: text !== ""; text: w.cur ? w.cur.body : ""; color: Theme.mute; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText }
                }
            }
        }
    }
}
