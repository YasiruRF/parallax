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
for b in parallax-session parallax-shell parallax-lock parallax-tty parallax-shot parallax-autostart; do
  [ -e "$DATA/bin/$b" ] || continue
  protect "$HOME/.local/bin/$b"; ln -sfn "$DATA/bin/$b" "$HOME/.local/bin/$b"
done

echo "== portals (file pickers, dark mode, Open With for snaps and Flatpaks)"
# xdg-desktop-portal reads <desktop>-portals.conf for the first name in XDG_CURRENT_DESKTOP; Ubuntu only ships GNOME and KDE ones
f="$HOME/.config/xdg-desktop-portal/hyprland-portals.conf"; protect "$f"; mkdir -p "$(dirname "$f")"; cp "$REPO/hypr/hyprland-portals.conf" "$f"

echo "== quickshell config link"
protect "$HOME/.config/quickshell/parallax"
mkdir -p "$HOME/.config/quickshell"; ln -sfn "$DATA/shell" "$HOME/.config/quickshell/parallax"

echo "== fonts"
mkdir -p "$HOME/.local/share/fonts/parallax"
# Geist as static weights (theme/fonts/static, cut by tools/gen-static-fonts.py): Qt fakes bold from the variable file
rm -f "$HOME/.local/share/fonts/parallax/"*
cp -a "$REPO/theme/fonts/static/"*.ttf "$REPO/theme/fonts/"BarlowCondensed-*.ttf "$HOME/.local/share/fonts/parallax/"
fc-cache -f "$HOME/.local/share/fonts" >/dev/null

echo "== icon theme (MacTahoe recoloured)"
if python3 "$REPO/theme/icons/build.py" --out "$DATA/icons-out" >/dev/null 2>&1; then
  protect "$HOME/.local/share/icons/Parallax"
  mkdir -p "$HOME/.local/share/icons"; rm -rf "$HOME/.local/share/icons/Parallax"; cp -a "$DATA/icons-out/Parallax" "$HOME/.local/share/icons/Parallax"
  rm -rf "$DATA/icons-out"; ICONS=1
else
  echo "   skipped (needs git access to fetch MacTahoe-icon-theme, or a checkout at ~/Documents/MacTahoe-icon-theme)"; ICONS=0
fi

echo "== pointer (macOS cursor theme, ful1e5/apple_cursor, GPL-3.0)"
# pinned release, checked against its hash; only cursor images and an index.theme are unpacked
CUR_URL="https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz"
CUR_SHA="9c6e5e13b068ce51a9e90a9abd6ce232ec7d25d4ceb05aa8ac76efbb99c76762"
CUR_TMP="$(mktemp -d)"
if curl -fsSL "$CUR_URL" -o "$CUR_TMP/c.tar.xz" && echo "$CUR_SHA  $CUR_TMP/c.tar.xz" | sha256sum -c --quiet - \
   && tar xJf "$CUR_TMP/c.tar.xz" -C "$CUR_TMP" --no-same-owner ./macOS ./LICENSE; then
  protect "$HOME/.local/share/icons/macOS"
  mkdir -p "$HOME/.local/share/icons"; rm -rf "$HOME/.local/share/icons/macOS"
  cp -a "$CUR_TMP/macOS" "$HOME/.local/share/icons/macOS"; cp "$CUR_TMP/LICENSE" "$HOME/.local/share/icons/macOS/LICENSE"
  CURSOR=1
else
  echo "   skipped (could not download $CUR_URL); the default pointer stays"; CURSOR=0
fi
rm -rf "$CUR_TMP"

echo "== GTK theme"
if command -v sassc >/dev/null && python3 "$REPO/theme/gtk/build.py" --out "$DATA/gtk-out" >/dev/null 2>&1; then
  protect "$HOME/.themes/Parallax"
  mkdir -p "$HOME/.themes"; rm -rf "$HOME/.themes/Parallax"; cp -a "$DATA/gtk-out/Parallax" "$HOME/.themes/Parallax"; rm -rf "$DATA/gtk-out"
  for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
    protect "$f"; mkdir -p "$(dirname "$f")"
    printf '[Settings]\ngtk-theme-name=Parallax\ngtk-application-prefer-dark-theme=1\ngtk-font-name=Geist 10\ngtk-decoration-layout=close,minimize,maximize:\n' > "$f"
    [ "${ICONS:-0}" = 1 ] && echo 'gtk-icon-theme-name=Parallax' >> "$f"
    [ "${CURSOR:-0}" = 1 ] && printf 'gtk-cursor-theme-name=macOS\ngtk-cursor-theme-size=24\n' >> "$f"
  done
else
  echo "   skipped (needs sassc and the MacTahoe checkout); apps will use the default theme"
fi

echo "== app title bars (traffic lights on the left, 38px, like the preview)"
for v in 3 4; do
  f="$HOME/.config/gtk-$v.0/gtk.css"; protect "$f"; mkdir -p "$(dirname "$f")"
  cp "$REPO/theme/gtk/overrides/gtk$v.css" "$f"
done
# GTK 4 apps read the button layout from gsettings (through the settings portal); the old value is restored by uninstall.sh
if command -v gsettings >/dev/null; then
  [ -f "$DATA/button-layout.orig" ] || gsettings get org.gnome.desktop.wm.preferences button-layout > "$DATA/button-layout.orig" 2>/dev/null || true
  gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:' 2>/dev/null || true
  # GTK apps take the pointer from gsettings, so they match the compositor's (hypr/hyprland.lua XCURSOR_THEME)
  if [ "${CURSOR:-0}" = 1 ]; then
    [ -f "$DATA/cursor-theme.orig" ] || gsettings get org.gnome.desktop.interface cursor-theme > "$DATA/cursor-theme.orig" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-theme 'macOS' 2>/dev/null || true
  fi
fi

echo
echo "installed. Next, once: sudo ./scripts/install-root.sh   (adds the 'Parallax' login session and the lock-screen PAM file)"
echo "Then log out and pick 'Parallax' from the gear icon on the GDM login screen."
echo "Or test on a spare TTY (Ctrl+Alt+F3): log in, run  parallax-tty"
