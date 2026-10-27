import QtQuick

// 26px round toggle button with a glyph; red when on.
Rectangle {
    id: r
    property bool on: false
    property string icon
    property bool hot: false          // parent row is hovered: use the light variant
    signal toggled()
    width: 26; height: 26; radius: 13
    color: on ? (hot ? Qt.rgba(1, 1, 1, 0.25) : Theme.accent) : Theme.raise
    border.width: on ? 0 : 1
    border.color: Theme.hairline
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Glyph { anchors.centerIn: parent; name: r.icon; size: 14; color: Theme.offwhite }
    MouseArea { anchors.fill: parent; onClicked: r.toggled() }
}
