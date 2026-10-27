import QtQuick
import Quickshell
import Quickshell.Wayland

// The desktop background: the ink wallpaper, cropped to fill. One layer-shell surface per screen.
Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.ink
            WlrLayershell.namespace: "parallax-wallpaper"
            WlrLayershell.layer: WlrLayer.Background
            Image {
                anchors.fill: parent
                source: Qt.resolvedUrl("../assets/wallpapers/parallax-ink.webp")
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
            }
        }
    }
}
