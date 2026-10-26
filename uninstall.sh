#!/usr/bin/env bash
# parallax uninstaller: removes exactly the files install.sh recorded.
set -euo pipefail

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="$DATA/parallax"
MANIFEST="$STATE/manifest"

[ -f "$MANIFEST" ] || { echo "parallax: nothing to uninstall"; exit 0; }

while IFS= read -r f; do
  rm -f -- "$f"
done < "$MANIFEST"

rm -f -- "$DATA/fonts/parallax/.uuid"  # written by fc-cache

# remove directories we created, deepest first, only if now empty
while IFS= read -r d; do
  rmdir -- "$d" 2>/dev/null || true
done < <(xargs -d '\n' -n1 dirname < "$MANIFEST" | sort -u | awk '{print length, $0}' | sort -rn | cut -d' ' -f2-)

rm -f "$MANIFEST"
rmdir "$STATE" 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true
echo "parallax: uninstalled"
