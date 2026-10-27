import QtQuick

// Text in the theme's faces. Line height is 1.3em like the preview's body text.
Text {
    property bool mono: false
    property bool caps: false
    color: Theme.offwhite
    font.family: mono ? Theme.fontMono : Theme.fontUi
    font.pixelSize: 13
    // Geist is a variable font: the weight goes to its wght axis too, or Qt synthesises bold from the regular face.
    // Set `wght` (not font.weight) on Labels.
    property int wght: Font.Medium
    font.weight: wght
    font.variableAxes: ({ "wght": wght })
    font.capitalization: caps ? Font.AllUppercase : Font.MixedCase
    renderType: Text.NativeRendering      // hinted like the browser; distance-field text blurs at 10-13px
    lineHeightMode: Text.FixedHeight
    lineHeight: Math.round(font.pixelSize * 1.3)
    verticalAlignment: Text.AlignVCenter
}
