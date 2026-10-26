#!/usr/bin/env bash
# parallax uninstaller: removes exactly the files install.sh recorded and restores any config apply.sh changed.
set -euo pipefail

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/parallax"
MANIFEST="$STATE/manifest"
BK="$STATE/backup"

# 1. restore (or remove) the config files apply.sh touched
if [ -d "$BK" ]; then
  while IFS= read -r -d '' b; do
    rel="${b#"$BK"/}"
    case "$rel" in
      *.absent) rm -f -- "$CONF/${rel%.absent}" ;;                       # it did not exist before: remove it
      *)        mkdir -p "$(dirname "$CONF/$rel")"; cp -f -- "$b" "$CONF/$rel" ;;
    esac
  done < <(find "$BK" -type f -print0)
  rm -rf "$BK"
fi

# 2. remove the installed files
if [ -f "$MANIFEST" ]; then
  while IFS= read -r f; do rm -f -- "$f"; done < "$MANIFEST"
  rm -f -- "$DATA/fonts/parallax/.uuid"                                  # written by fc-cache
  while IFS= read -r d; do rmdir -- "$d" 2>/dev/null || true
  done < <(xargs -d '\n' -n1 dirname < "$MANIFEST" | sort -u | awk '{print length, $0}' | sort -rn | cut -d' ' -f2-)
  rm -f "$MANIFEST"
else
  echo "parallax: nothing was installed"
fi
rmdir "$STATE" 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true
echo "parallax: uninstalled"
