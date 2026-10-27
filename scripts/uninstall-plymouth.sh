#!/usr/bin/env bash
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
DEST=/usr/share/plymouth/themes/parallax
PREV=/var/lib/parallax-plymouth.prev
update-alternatives --remove default.plymouth "$DEST/parallax.plymouth" || true
if [ -s "$PREV" ] && [ -f "$(cat "$PREV")" ]; then update-alternatives --set default.plymouth "$(cat "$PREV")" || true; fi
rm -rf "$DEST" "$PREV"
update-initramfs -u
echo "boot splash removed"
