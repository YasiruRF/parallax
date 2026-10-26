/*
    Parallax lock screen clock. Derived from Breeze's Clock.qml (David Edmundson, LGPL-2.0-or-later).
    Time in Barlow Condensed ExtraBold, date in Geist Mono caps, per the design guide.
*/
import QtQuick 2.8
import QtQuick.Layouts 1.1
import QtQuick.Controls 2.5 as QQC2
import org.kde.plasma.core 2.0 as PlasmaCore

ColumnLayout {
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    spacing: 4

    QQC2.Label {
        text: Qt.formatTime(timeSource.data["Local"]["DateTime"], "hh:mm")
        color: PlasmaCore.ColorScope.textColor
        style: softwareRendering ? Text.Outline : Text.Normal
        styleColor: softwareRendering ? PlasmaCore.ColorScope.backgroundColor : "transparent"
        font.family: "Barlow Condensed"
        font.weight: Font.ExtraBold
        font.pixelSize: 168
        Layout.alignment: Qt.AlignHCenter
    }
    QQC2.Label {
        text: Qt.formatDate(timeSource.data["Local"]["DateTime"], "dddd, d MMMM")
        color: "#8D8D92"
        style: softwareRendering ? Text.Outline : Text.Normal
        styleColor: softwareRendering ? PlasmaCore.ColorScope.backgroundColor : "transparent"
        font.family: "Geist Mono"
        font.pixelSize: 15
        font.letterSpacing: 2
        font.capitalization: Font.AllUppercase
        Layout.alignment: Qt.AlignHCenter
    }
    PlasmaCore.DataSource {
        id: timeSource
        engine: "time"
        connectedSources: ["Local"]
        interval: 1000
    }
}
