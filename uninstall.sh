#!/usr/bin/env bash
# parallax uninstaller: removes exactly the files install.sh recorded.
set -euo pipefail

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="$DATA/parallax"
MANIFEST="$STATE/manifest"

[ -f "$MANIFEST" ] || { echo "parallax: nothing to uninstall"; exit 0; }

while IFS= read -r f; do
  rm -f -- "$f"
  rmdir -p --ignore-fail-on-non-empty -- "$(dirname "$f")" 2>/dev/null || true
done < "$MANIFEST"

rm -f "$MANIFEST"
rmdir "$STATE" 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true
echo "parallax: uninstalled"
