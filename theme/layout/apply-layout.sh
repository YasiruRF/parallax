#!/usr/bin/env bash
# Rebuild the Parallax top bar in the running Plasma session (for a profile that already has panels).
# A brand new Plasma profile gets this layout by itself on first login, from the look-and-feel package.
set -euo pipefail
JS="/usr/share/parallax-desktop/layout/top-bar.js"
[ -f "$JS" ] || JS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/top-bar.js"
qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$JS")"
echo "parallax: top bar rebuilt"
