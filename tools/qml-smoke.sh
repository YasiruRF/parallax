#!/usr/bin/env bash
# Loads the whole shell in Quickshell on Qt's offscreen platform and prints every QML error.
# No compositor, seat or session is touched: private D-Bus, scratch XDG_RUNTIME_DIR, fake HOME.
# PanelWindow needs a layer-shell compositor, so a scratch copy swaps it for a plain Qt window; everything else is the real code.
# Usage: tools/qml-smoke.sh [seconds]
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
P="${PARALLAX_PREFIX:-$HOME/.local/parallax}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/xdg" "$T/home" "$T/repo"; chmod 700 "$T/xdg"
cp -rL "$REPO/shell" "$T/repo/"            # -L: shell/assets is a symlink in the repo
# the recoloured icon theme, if it was built (python3 theme/icons/build.py), so icon lookups are exercised too
if [ -d "$REPO/theme/icons/out/Parallax" ]; then mkdir -p "$T/home/.local/share/icons"; cp -a "$REPO/theme/icons/out/Parallax" "$T/home/.local/share/icons/"; fi
cd "$T/repo/shell"
sed -i 's/\bPanelWindow\b/StubWin/g; /WlrLayershell\./d' *.qml
# a driver that exercises the UI (every popover, Control Center pages, Spotlight, Launchpad, Mission Control, to-do, a notification).
# It never touches brightness or any hardware setting.
python3 - <<'PY'
s = open("shell.qml").read()
i = s.rstrip().rfind("}")
driver = """
    Item {
        id: drv
        property int n: 0
        readonly property string sn: Quickshell.screens.length ? Quickshell.screens[0].name : ""
        readonly property var steps: [
            () => Quickshell.execDetached(["notify-send", "parallax smoke", "hello"]),
            () => Ui.openPop("logo", drv.sn, 100), () => Ui.openPop("bat", drv.sn, 900), () => Ui.openPop("nc", drv.sn, 500),
            () => { Ui.openPop("todo", drv.sn, 500); Ui.addTodo("smoke task"); Ui.addTodo("second"); },
            () => { Ui.toggleTodo(0); Ui.removeTodo(1); Ui.clearDone(); },
            () => Ui.openPop("cc", drv.sn, 900), () => { Ui.ccPage = "wifi"; }, () => { Ui.ccPage = "bt"; }, () => { Ui.ccPage = "sound"; }, () => { Ui.ccPage = "main"; },
            () => { Ui.dnd = true; Ui.focusMode = true; Ui.lowPower = false; }, () => { Ui.dnd = false; Ui.focusMode = false; },
            () => { Ui.pop = ""; Ui.launcher = "spotlight"; }, () => { Ui.launcher = "launchpad"; }, () => { Ui.launcher = ""; },
            () => { Ui.mc = true; }, () => { Ui.mc = false; },
            () => console.log("SMOKE-FACT notifications:", Notifs.items.length, "todos:", Ui.todos.length, "apps:", DesktopEntries.applications.values.length, "screens:", Quickshell.screens.length, "pop:", JSON.stringify(Ui.pop), "launcher:", JSON.stringify(Ui.launcher), "mc:", Ui.mc, "ccPage:", Ui.ccPage, "canMirror:", Ui.canMirror),
            () => console.log("SMOKE-DRIVER-COMPLETE")
        ]
        Timer { interval: 600; running: true; repeat: true; onTriggered: { if (drv.n < drv.steps.length) { console.log("SMOKE-STEP", drv.n); drv.steps[drv.n](); drv.n++ } } }
    }
"""
open("shell.qml", "w").write(s[:i] + driver + s[i:])
PY
printf 'import QtQuick\nQtObject { property bool top; property bool bottom; property bool left; property bool right }\n' > StubAnchors.qml
printf 'import QtQuick\nQtObject { property int top; property int bottom; property int left; property int right }\n' > StubMargins.qml
cat > StubWin.qml <<'QML'
import QtQuick
import QtQuick.Window
Window {
    default property alias content: holder.data
    property var screen
    property StubAnchors anchors: StubAnchors {}
    property StubMargins margins: StubMargins {}
    property int exclusiveZone
    property int exclusionMode
    property var mask
    property real implicitWidth: 100
    property real implicitHeight: 100
    width: Math.max(1, implicitWidth); height: Math.max(1, implicitHeight)
    visible: true
    Item { id: holder; anchors.fill: parent }
}
QML
printf "StubWin StubWin.qml\nStubAnchors StubAnchors.qml\nStubMargins StubMargins.qml\n" >> qmldir
# A private Xvfb gives Qt the real xcb platform theme (icon lookup needs it; the offscreen platform has no icon search paths).
RUN=(dbus-run-session -- "$P/bin/quickshell" -p "$T/repo/shell"); PLAT=offscreen
if command -v xvfb-run >/dev/null; then RUN=(xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" "${RUN[@]}"); PLAT=xcb; fi
env -i HOME="$T/home" PATH="$P/bin:/usr/bin:/bin" XDG_RUNTIME_DIR="$T/xdg" QT_QPA_PLATFORM=$PLAT QML_IMPORT_PATH="$P/lib/qml" \
  timeout "${1:-25}" "${RUN[@]}" 2>&1 \
  | grep -vE '^\s*$|locale|UTF-8|reconfigure|for more info|Saving logs|Launching config|Shell ID|quickshell.ipc|SMOKE-STEP' | cut -c1-260 || true
echo "(smoke test finished)"
