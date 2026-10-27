import QtQuick

// .pop .row: leading slot, growing title (+ optional small line), meta, trailing slot. Padding 6/8, radius 8, red on hover.
Hit {
    id: r
    default property alias trailing: tail.data
    property alias leading: lead.data
    property string title
    property string sub
    property string meta
    property bool hoverable: true
    property bool boldTitle: false
    property bool strike: false
    property color titleColor: fg
    width: parent ? parent.width : 300
    implicitHeight: Math.max(lead.height, textCol.implicitHeight, tail.height, metaText.height) + 12
    radius: 8
    color: hoverable && hovered ? Theme.hoverBg : "transparent"
    fg: hoverable && hovered ? Theme.hoverFg : Theme.offwhite
    readonly property color subFg: hoverable && hovered ? Theme.hoverFg : Theme.mute

    Row {
        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
        spacing: 10
        Row { id: lead; anchors.verticalCenter: parent.verticalCenter; spacing: 10 }
        Column {
            id: textCol
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - lead.width - tail.width - (lead.width > 0 ? 10 : 0) - (tail.width > 0 ? 10 : 0) - metaText.width - (metaText.width > 0 ? 10 : 0)
            spacing: 1          // CSS: 2px margin, but Qt's 11px mono line is 1px taller than 1.3em
            Label { width: parent.width; text: r.title; color: r.titleColor; elide: Text.ElideRight; wght: r.boldTitle ? Font.Bold : Font.Medium; font.strikeout: r.strike }
            Label { visible: r.sub !== ""; width: parent.width; text: r.sub; color: r.subFg; mono: true; font.pixelSize: 11; elide: Text.ElideRight }
        }
        Label { id: metaText; anchors.verticalCenter: parent.verticalCenter; text: r.meta; color: r.subFg; mono: true; font.pixelSize: 11; width: text === "" ? 0 : implicitWidth }
        Row { id: tail; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
    }
}
