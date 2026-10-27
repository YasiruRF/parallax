import QtQuick

// A rounded, hairline-bordered surface. The compositor blurs what is behind it (layer rules in hypr/hyprland.lua).
Rectangle {
    property color fill: Theme.popBg
    color: fill
    border.width: 1
    border.color: Theme.hairline
    antialiasing: true
}
