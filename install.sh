#!/usr/bin/env bash
# parallax installer (per-user, no sudo). Records every file it writes in a manifest
# so uninstall.sh can remove exactly what was installed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="$DATA/parallax"
MANIFEST="$STATE/manifest"

mkdir -p "$STATE"
: > "$MANIFEST"

install_file() {  # install_file <src> <dest>
  mkdir -p "$(dirname "$2")"
  cp -f "$1" "$2"
  echo "$2" >> "$MANIFEST"
}

# fonts
for f in "$ROOT"/theme/fonts/*.ttf "$ROOT"/theme/fonts/OFL-*.txt; do
  install_file "$f" "$DATA/fonts/parallax/$(basename "$f")"
done
fc-cache -f "$DATA/fonts/parallax" >/dev/null 2>&1 || true

# colour scheme
for f in "$ROOT"/theme/colors/*.colors; do
  install_file "$f" "$DATA/color-schemes/$(basename "$f")"
done

echo "parallax: installed $(wc -l < "$MANIFEST") files (manifest: $MANIFEST)"
