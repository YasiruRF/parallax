import QtQuick

// The preview's box-shadow (--shadow-window or --shadow-small) behind its parent, from a pre-rendered 9-patch
// (tools/gen-shadows.py): a static texture, no blur at run time. Like CSS, nothing is drawn under the element itself.
BorderImage {
    property bool small: false
    property int radius: 16                                  // one of the generated radii
    readonly property int pad: small ? 36 : 90               // 3 sigma of the CSS blur
    readonly property int dy: small ? 8 : 24
    z: -1
    source: "img/shadow-" + (small ? "small" : "window") + "-" + radius + ".png"
    x: -pad; y: -pad - dy
    width: parent.width + pad * 2
    height: parent.height + (pad + dy) * 2
    border { left: pad + radius; right: pad + radius; top: pad + dy + radius; bottom: pad + dy + radius }
    smooth: false
}
