#!/usr/bin/env bash
# Renders the real shell QML into ONE 1920x1080 scene (each layer-shell window becomes an item placed the way the compositor
# would place it, stacked by layer) and saves a PNG per UI state, for side-by-side comparison with preview/ screenshots.
# Like qml-smoke.sh: no compositor, seat or session is touched (private Xvfb + D-Bus, fake HOME). Blur is not simulated.
# Usage: tools/qml-shot.sh OUTDIR [state ...]   states: desktop logo nc todo cc bat spotlight launchpad mc splash
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
P="${PARALLAX_PREFIX:-$HOME/.local/parallax}"
OUT="$(mkdir -p "$1" && cd "$1" && pwd)"; shift
STATES="${*:-desktop logo nc todo cc bat spotlight launchpad mc splash}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/xdg" "$T/home/.local/share/fonts" "$T/repo"; chmod 700 "$T/xdg"
cp "$REPO"/theme/fonts/static/*.ttf "$REPO"/theme/fonts/BarlowCondensed-*.ttf "$T/home/.local/share/fonts/"
for d in "$REPO/theme/icons/out/Parallax" "$HOME/.local/share/icons/Parallax"; do
  [ -d "$d" ] && { mkdir -p "$T/home/.local/share/icons"; cp -a "$d" "$T/home/.local/share/icons/"; break; }
done
cp -rL "$REPO/shell" "$T/repo/"
cd "$T/repo/shell"
python3 - "$OUT" "$STATES" <<'PY'
import re, glob, sys
out, states = sys.argv[1], sys.argv[2].split()
Z = {"Background": 0, "Bottom": 1, "Top": 2, "Overlay": 3}
for f in glob.glob("*.qml"):
    s = open(f).read()
    if "PanelWindow" not in s: continue
    s = re.sub(r"\bPanelWindow\b", "StubWin", s)
    s = re.sub(r"WlrLayershell\.layer:\s*WlrLayer\.(\w+)", lambda m: "layerZ: %d" % Z[m.group(1)], s)
    s = re.sub(r"^\s*WlrLayershell\.\w+:.*$", "", s, flags=re.M)
    # window-level `anchors { top: true ... }` are edges, not item anchors
    s = re.sub(r"anchors\s*\{(\s*(?:top|bottom|left|right)\s*:\s*(?:true|false|align))", r"edges {\1", s)
    open(f, "w").write(s)
open("StubEdges.qml", "w").write("import QtQuick\nQtObject { property bool top; property bool bottom; property bool left; property bool right }\n")
open("StubMargins.qml", "w").write("import QtQuick\nQtObject { property int top; property int bottom; property int left; property int right }\n")
open("StubHost.qml", "w").write("pragma Singleton\nimport QtQuick\nQtObject { property Item root: null }\n")
open("StubWin.qml", "w").write("""import QtQuick
Item {
    id: w
    default property alias content: holder.data
    property Item contentItem: holder
    property var screen
    property StubEdges edges: StubEdges {}
    property StubMargins margins: StubMargins {}
    property int exclusiveZone
    property int exclusionMode
    property var mask
    property color color: "transparent"
    property int layerZ: 2
    parent: StubHost.root
    z: layerZ * 100
    width: edges.left && edges.right ? 1920 : Math.max(1, implicitWidth)
    height: edges.top && edges.bottom ? 1080 : Math.max(1, implicitHeight)
    x: edges.left ? margins.left : edges.right ? 1920 - width - margins.right : Math.round((1920 - width) / 2)
    y: edges.top ? margins.top : edges.bottom ? 1080 - height - margins.bottom : Math.round((1080 - height) / 2)
    Rectangle { anchors.fill: parent; color: w.color }
    Item { id: holder; anchors.fill: parent }
}
""")
open("qmldir", "a").write("StubWin StubWin.qml\nStubEdges StubEdges.qml\nStubMargins StubMargins.qml\nsingleton StubHost StubHost.qml\n")
acts = {
    "desktop": "Ui.closeAll()", "logo": 'Ui.openPop("logo", Quickshell.screens[0].name)', "nc": 'Ui.openPop("nc", Quickshell.screens[0].name)', "todo": 'Ui.openPop("todo", Quickshell.screens[0].name)',
    "cc": 'Ui.openPop("cc", Quickshell.screens[0].name)', "bat": 'Ui.openPop("bat", Quickshell.screens[0].name)', "spotlight": 'Ui.launcher = "spotlight"',
    "launchpad": 'Ui.launcher = "launchpad"', "mc": "Ui.mc = true", "splash": "Ui.splash = true",
}
steps = []
for st in states:
    steps.append("() => { Ui.closeAll(); Ui.splash = false }")
    steps.append("() => { %s }" % acts[st])
    steps.append("() => {}")
    steps.append('() => stubWin.contentItem.grabToImage(r => r.saveToFile("%s/%s.png"))' % (out, st))
steps.append('() => Qt.quit()')
s = open("shell.qml").read()
i = s.rstrip().rfind("}")
driver = """
    Window {
        id: stubWin
        width: 1920; height: 1080; visible: true; color: "black"
        Component.onCompleted: StubHost.root = contentItem
    }
    Item {
        id: drv
        property int n: 0
        readonly property var steps: [ %s ]
        Timer { interval: 900; running: true; repeat: true; onTriggered: { if (drv.n < drv.steps.length) { drv.steps[drv.n](); drv.n++ } } }
    }
""" % ",\n".join(steps)
s = s[:i] + driver + s[i:]
s = s.replace("import QtQuick\n", "import QtQuick\nimport QtQuick.Window\n", 1)
open("shell.qml", "w").write(s)
PY
env -i PARALLAX_NO_SPLASH=1 HOME="$T/home" PATH="$P/bin:/usr/bin:/bin" XDG_RUNTIME_DIR="$T/xdg" QT_QPA_PLATFORM=xcb QML_IMPORT_PATH="$P/lib/qml" \
  timeout 120 xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" dbus-run-session -- "$P/bin/quickshell" -p "$T/repo/shell" 2>&1 \
  | grep -E 'ERROR|qml:|TypeError|ReferenceError|Cannot|not a type|is not' | grep -v pipewire | cut -c1-240 || true
ls "$OUT"
