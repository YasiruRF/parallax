import QtQuick

// Section label: 10px mono, uppercase, muted. `nc` uses the notification-centre padding (6 10 2) instead of (8 8 4).
Label {
    property bool nc: false
    mono: true
    caps: true
    color: Theme.mute
    font.pixelSize: 10
    font.letterSpacing: 1.5
    leftPadding: nc ? 10 : 8
    rightPadding: nc ? 10 : 8
    topPadding: nc ? 6 : 8
    bottomPadding: nc ? 2 : 4
}
