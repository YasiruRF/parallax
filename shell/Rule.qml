import QtQuick

// hr: 1px hairline with 6px above and below; inset 4 in popovers, 8 in the logo menu.
Item {
    property int inset: 4
    width: parent ? parent.width : 100
    height: 13
    Rectangle { x: parent.inset; width: parent.width - parent.inset * 2; height: 1; y: 6; color: Theme.hairline }
}
