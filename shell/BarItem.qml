import QtQuick

// One cell inside a bar pill: 18px tall, 8px radius, red on hover or while its popover is open.
Hit {
    id: b
    default property alias content: row.data
    property int pad: 8
    implicitHeight: 18
    implicitWidth: row.implicitWidth + pad * 2
    radius: 8
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
    }
}
