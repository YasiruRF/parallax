#!/usr/bin/env bash
# Undo install.sh: restore everything it overwrote, delete what it created. Leaves ~/.local/parallax (the build) alone.
set -euo pipefail
DATA="$HOME/.local/share/parallax"; BACKUP="$DATA/backup"; MANIFEST="$DATA/manifest"
if [ -f "$MANIFEST" ]; then
  while read -r p; do rm -rf "$p"; [ -e "$BACKUP$p" ] || [ -L "$BACKUP$p" ] && { mkdir -p "$(dirname "$p")"; cp -a "$BACKUP$p" "$p"; }; done < "$MANIFEST"
fi
for p in "$HOME/.local/bin/parallax-"* "$HOME/.config/quickshell/parallax" "$HOME/.themes/Parallax" "$HOME/.local/share/icons/Parallax" "$HOME/.local/share/icons/macOS"; do
  [ -e "$p" ] || [ -L "$p" ] || continue; grep -qxF "$p" "$MANIFEST" 2>/dev/null || rm -rf "$p"
done
if [ -f "$DATA/button-layout.orig" ] && command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.wm.preferences button-layout "$(tr -d "'" < "$DATA/button-layout.orig")" 2>/dev/null || true; rm -f "$DATA/button-layout.orig"
fi
if [ -f "$DATA/cursor-theme.orig" ] && command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface cursor-theme "$(tr -d "'" < "$DATA/cursor-theme.orig")" 2>/dev/null || true; rm -f "$DATA/cursor-theme.orig"
fi
rm -rf "$HOME/.local/share/fonts/parallax"; fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
rm -rf "$BACKUP" "$DATA/shell" "$DATA/hypr" "$DATA/bin" "$DATA/assets" "$DATA/theme" "$DATA/gtk-out" "$DATA/icons-out" "$DATA/manifest"
echo "uninstalled (to-dos in $DATA/todo.json and the build in ~/.local/parallax are kept; run sudo scripts/uninstall-root.sh for the login entry)"
