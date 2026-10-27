#!/usr/bin/env bash
# OPTIONAL root step: the Parallax boot splash (mark, wordmark, thin red progress line on Ink).
# It rebuilds the initramfs, so it is not part of install-root.sh. Undo with scripts/uninstall-plymouth.sh.
# Usage: sudo ./scripts/install-plymouth.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
DEST=/usr/share/plymouth/themes/parallax
PREV=/var/lib/parallax-plymouth.prev

mkdir -p "$(dirname "$PREV")"
[ -f "$PREV" ] || readlink -f /etc/alternatives/default.plymouth > "$PREV" 2>/dev/null || true   # remember what to go back to
rm -rf "$DEST"; mkdir -p "$DEST"
cp "$REPO"/theme/plymouth/parallax/* "$DEST/"
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth "$DEST/parallax.plymouth" 300
update-alternatives --set default.plymouth "$DEST/parallax.plymouth"
update-initramfs -u
echo "boot splash installed. Previous theme was: $(cat "$PREV"). Reboot to see it."
