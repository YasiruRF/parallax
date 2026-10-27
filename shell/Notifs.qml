pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The notification daemon. Notifications land in `items` (shown in the notification centre) and in `toast` for a few seconds.
Singleton {
    id: n
    property var items: []                 // newest first: { id, app, summary, body, at }
    property var toast: null
    signal arrived()
    readonly property bool quiet: Ui.dnd || Ui.focusMode

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: false
        imageSupported: false
        onNotification: note => {
            note.tracked = true
            const it = { id: note.id, app: note.appName, summary: note.summary, body: note.body, at: new Date() }
            n.items = [it].concat(n.items).slice(0, 50)
            if (!n.quiet) { n.toast = it; toastTimer.restart(); n.arrived() }
        }
    }
    Timer { id: toastTimer; interval: 5000; onTriggered: n.toast = null }

    function dismiss(i) { const a = items.slice(); a.splice(i, 1); items = a }
    function clear() { items = [] }
    function ago(d) {
        const s = Math.floor((new Date() - d) / 1000)
        return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + "m" : Math.floor(s / 3600) + "h"
    }
}
