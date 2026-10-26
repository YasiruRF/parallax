#!/usr/bin/env bash
# parallax installer (per-user, no sudo).
#
#   ./install.sh            place the theme files under your home (nothing is switched on)
#   ./install.sh --apply    also make the current Plasma profile use the theme (config files are backed up first)
#
# Every file written is recorded in a manifest so ./uninstall.sh can remove exactly what was installed and
# restore any config it changed. XDG_DATA_HOME / XDG_CONFIG_HOME are honoured (the nested test session uses that).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/parallax"
MANIFEST="$STATE/manifest"
APPLY=0; [ "${1:-}" = "--apply" ] && APPLY=1

mkdir -p "$STATE"
: > "$MANIFEST"

install_file() {  # install_file <src> <dest>
  mkdir -p "$(dirname "$2")"
  cp -f "$1" "$2"
  echo "$2" >> "$MANIFEST"
}
install_tree() {  # install_tree <src dir> <dest dir>
  (cd "$1" && find . -type f -print0) | while IFS= read -r -d '' f; do install_file "$1/$f" "$2/${f#./}"; done
}

# regenerate the generated themes when python is around (their outputs are also committed)
if command -v python3 >/dev/null 2>&1; then
  python3 "$ROOT/theme/plasma/build.py" >/dev/null
  python3 "$ROOT/theme/kvantum/build.py" >/dev/null
  python3 "$ROOT/theme/aurorae/build.py" >/dev/null
  python3 "$ROOT/theme/look-and-feel/build.py" >/dev/null
  python3 "$ROOT/theme/latte/build.py" >/dev/null
fi

# fonts
for f in "$ROOT"/theme/fonts/*.ttf "$ROOT"/theme/fonts/OFL-*.txt; do
  install_file "$f" "$DATA/fonts/parallax/$(basename "$f")"
done
fc-cache -f "$DATA/fonts/parallax" >/dev/null 2>&1 || true

# colour scheme, Plasma desktop theme, Kvantum (Qt widget style), wallpaper
for f in "$ROOT"/theme/colors/*.colors; do install_file "$f" "$DATA/color-schemes/$(basename "$f")"; done
install_tree "$ROOT/theme/plasma/parallax" "$DATA/plasma/desktoptheme/parallax"
install_tree "$ROOT/theme/kvantum/Parallax" "$CONF/Kvantum/Parallax"
install_file "$ROOT/assets/wallpapers/parallax-ink.png" "$DATA/wallpapers/parallax/contents/images/2560x1440.png"
install_file "$ROOT/assets/logo/mark.svg" "$DATA/icons/hicolor/scalable/apps/parallax.svg"      # the launcher icon (name: parallax)
install_file "$ROOT/theme/latte/Parallax.layout.latte" "$DATA/parallax-desktop/latte/Parallax.layout.latte"
install_file "$ROOT/theme/wallpaper-metadata.desktop" "$DATA/wallpapers/parallax/metadata.desktop"

# GTK theme: generated from MacTahoe (needs sassc and a MacTahoe checkout); skipped quietly when unavailable
if command -v python3 >/dev/null 2>&1 && command -v sassc >/dev/null 2>&1; then
  python3 "$ROOT/theme/gtk/build.py" >/dev/null 2>&1 || echo "parallax: GTK theme not generated (MacTahoe source or sassc missing)"
fi
[ -d "$ROOT/theme/gtk/out/Parallax" ] && install_tree "$ROOT/theme/gtk/out/Parallax" "$DATA/themes/Parallax"

# optional pieces, installed when they exist in this checkout
[ -d "$ROOT/theme/aurorae/parallax" ]          && install_tree "$ROOT/theme/aurorae/parallax" "$DATA/aurorae/themes/parallax"
[ -d "$ROOT/theme/look-and-feel/org.parallax.desktop" ] && install_tree "$ROOT/theme/look-and-feel/org.parallax.desktop" "$DATA/plasma/look-and-feel/org.parallax.desktop"

echo "parallax: installed $(wc -l < "$MANIFEST") files (manifest: $MANIFEST)"
if [ "$APPLY" = 1 ]; then "$ROOT/theme/apply.sh"; fi
