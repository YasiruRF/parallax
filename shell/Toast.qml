import QtQuick
import Quickshell
import Quickshell.Wayland

// Incoming notification banner: top right, springs in, eases out.
Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: w
            required property var modelData
            screen: modelData
            anchors { top: true; right: true }
            margins { top: 40; right: 12 }
            implicitWidth: 330 + 60
            implicitHeight: card.height + 40
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: card }
            visible: slide.x < 380 || Notifs.toast !== null
            WlrLayershell.namespace: "parallax-pop"
            WlrLayershell.layer: WlrLayer.Overlay
            property var cur: null
            Connections { target: Notifs; function onToastChanged() { if (Notifs.toast) w.cur = Notifs.toast } }

            Glass {
                id: card
                width: 330; height: body.implicitHeight + 24
                radius: 14; fill: Theme.menuBg
                transform: Translate { id: slide; x: Notifs.toast ? 0 : 380
                    Behavior on x { NumberAnimation { duration: Notifs.toast ? Theme.slow : Theme.base; easing.type: Notifs.toast ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.1; easing.bezierCurve: Theme.ease } } }
                MouseArea { anchors.fill: parent; onClicked: Notifs.toast = null }
                Column {
                    id: body
                    x: 14; y: 12; width: parent.width - 28; spacing: 4
                    Label { text: w.cur ? w.cur.app : ""; mono: true; caps: true; color: Theme.accentText; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Label { width: parent.width; text: w.cur ? w.cur.summary : ""; font.weight: Font.DemiBold; wrapMode: Text.Wrap }
                    Label { width: parent.width; visible: text !== ""; text: w.cur ? w.cur.body : ""; color: Theme.mute; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                }
            }
        }
    }
}
