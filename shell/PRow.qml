import QtQuick

// A popover row: icon/leading slot, growing title (+ optional small subtitle), trailing slot. Red on hover.
Hit {
    id: r
    default property alias trailing: tail.data
    property alias leading: lead.data
    property string title
    property string sub
    property string meta
    property bool hoverable: true
    property bool boldTitle: false
    width: parent ? parent.width : 300
    height: Math.max(34, textCol.implicitHeight + 12)
    radius: 8
    active: false
    // rows that host a slider or switch can opt out of the red fill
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
            spacing: 2
            Label { width: parent.width; text: r.title; color: r.fg; elide: Text.ElideRight; font.weight: r.boldTitle ? Font.DemiBold : Font.Medium }
            Label { visible: r.sub !== ""; width: parent.width; text: r.sub; color: r.subFg; mono: true; font.pixelSize: 11; elide: Text.ElideRight }
        }
        Label { id: metaText; anchors.verticalCenter: parent.verticalCenter; text: r.meta; color: r.subFg; mono: true; font.pixelSize: 11; width: text === "" ? 0 : implicitWidth }
        Row { id: tail; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
    }
}
