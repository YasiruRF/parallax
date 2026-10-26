#!/usr/bin/env bash
# Put back the config files theme/apply.sh changed (from its backups) and forget the backups.
set -euo pipefail
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"; CONF="${XDG_CONFIG_HOME:-$HOME/.config}"; BK="$DATA/parallax/backup"
[ -d "$BK" ] || { echo "parallax: nothing to restore"; exit 0; }
while IFS= read -r -d '' b; do
  rel="${b#"$BK"/}"
  case "$rel" in
    *.absent) rm -f -- "$CONF/${rel%.absent}" ;;
    *)        mkdir -p "$(dirname "$CONF/$rel")"; cp -f -- "$b" "$CONF/$rel" ;;
  esac
done < <(find "$BK" -type f -print0)
rm -rf "$BK"; rmdir "$DATA/parallax" 2>/dev/null || true
qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
echo "parallax: previous settings restored (log out and in to see everything revert)"
