#!/usr/bin/env bash
# Per-user install of the parallax desktop (no root). Run tools/build-hyprland.sh first.
# Everything it overwrites is copied to ~/.local/share/parallax/backup and listed in the manifest; uninstall.sh restores it.
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${PARALLAX_PREFIX:-$HOME/.local/parallax}"
DATA="$HOME/.local/share/parallax"
BACKUP="$DATA/backup"
MANIFEST="$DATA/manifest"

[ -x "$PREFIX/bin/Hyprland" ] && [ -x "$PREFIX/bin/quickshell" ] || { echo "Hyprland/Quickshell not built: run tools/build-hyprland.sh first"; exit 1; }
[ -f "$PREFIX/lib/hypr/libparallax-fx.so" ] || { echo "plugins not built: run tools/build-hyprland.sh plugins"; exit 1; }
mkdir -p "$DATA" "$BACKUP"; touch "$MANIFEST"

# back up a path once, then record it
protect() {
  local p="$1"
  grep -qxF "$p" "$MANIFEST" && return 0
  if [ -e "$p" ] || [ -L "$p" ]; then mkdir -p "$BACKUP$(dirname "$p")"; cp -a "$p" "$BACKUP$p"; fi
  echo "$p" >> "$MANIFEST"          # no backup copy means it did not exist: uninstall just deletes it
}

echo "== files"
# Quickshell will not load files outside the shell folder, so shell/assets (a symlink to ../assets in the repo) is copied as real files
rm -rf "$DATA/shell" "$DATA/assets"; cp -aL "$REPO/shell" "$DATA/shell"
for d in hypr bin; do rm -rf "$DATA/$d"; cp -a "$REPO/$d" "$DATA/$d"; done
mkdir -p "$DATA/theme"; cp -a "$REPO/theme/colors" "$DATA/theme/"
chmod +x "$DATA/bin/"*

echo "== commands"
mkdir -p "$HOME/.local/bin"
for b in parallax-session parallax-shell parallax-lock parallax-tty; do
  [ -e "$DATA/bin/$b" ] || continue
  protect "$HOME/.local/bin/$b"; ln -sfn "$DATA/bin/$b" "$HOME/.local/bin/$b"
done

echo "== quickshell config link"
protect "$HOME/.config/quickshell/parallax"
mkdir -p "$HOME/.config/quickshell"; ln -sfn "$DATA/shell" "$HOME/.config/quickshell/parallax"

echo "== fonts"
mkdir -p "$HOME/.local/share/fonts/parallax"
cp -a "$REPO/theme/fonts/"*.ttf "$HOME/.local/share/fonts/parallax/"
fc-cache -f "$HOME/.local/share/fonts" >/dev/null

echo "== icon theme (MacTahoe recoloured)"
if python3 "$REPO/theme/icons/build.py" --out "$DATA/icons-out" >/dev/null 2>&1; then
  protect "$HOME/.local/share/icons/Parallax"
  mkdir -p "$HOME/.local/share/icons"; rm -rf "$HOME/.local/share/icons/Parallax"; cp -a "$DATA/icons-out/Parallax" "$HOME/.local/share/icons/Parallax"
  rm -rf "$DATA/icons-out"; ICONS=1
else
  echo "   skipped (needs git access to fetch MacTahoe-icon-theme, or a checkout at ~/Documents/MacTahoe-icon-theme)"; ICONS=0
fi

echo "== GTK theme"
if command -v sassc >/dev/null && python3 "$REPO/theme/gtk/build.py" --out "$DATA/gtk-out" >/dev/null 2>&1; then
  protect "$HOME/.themes/Parallax"
  mkdir -p "$HOME/.themes"; rm -rf "$HOME/.themes/Parallax"; cp -a "$DATA/gtk-out/Parallax" "$HOME/.themes/Parallax"; rm -rf "$DATA/gtk-out"
  for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
    protect "$f"; mkdir -p "$(dirname "$f")"
    printf '[Settings]\ngtk-theme-name=Parallax\ngtk-application-prefer-dark-theme=1\ngtk-font-name=Geist 10\n' > "$f"
    [ "${ICONS:-0}" = 1 ] && echo 'gtk-icon-theme-name=Parallax' >> "$f"
  done
else
  echo "   skipped (needs sassc and the MacTahoe checkout); apps will use the default theme"
fi

echo
echo "installed. Next, once: sudo ./scripts/install-root.sh   (adds the 'Parallax' login session and the lock-screen PAM file)"
echo "Then log out and pick 'Parallax' from the gear icon on the GDM login screen."
echo "Or test on a spare TTY (Ctrl+Alt+F3): log in, run  parallax-tty"
