import QtQuick

Text {
    property bool mono: false
    property bool caps: false
    color: Theme.offwhite
    font.family: mono ? Theme.fontMono : Theme.fontUi
    font.pixelSize: 13
    font.weight: Font.Medium
    font.capitalization: caps ? Font.AllUppercase : Font.MixedCase
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
}
