#!/usr/bin/env bash
# Prove install --apply followed by uninstall leaves a home folder exactly as it was.
# Uses a brand-new throwaway HOME seeded with some existing config; compares every file by checksum.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d /tmp/parallax-roundtrip-work.XXXXXX)"; T="$(mktemp -d /tmp/parallax-roundtrip.XXXXXX)"   # W holds the test's own bookkeeping, outside the home being checked
export HOME="$T" XDG_CONFIG_HOME="$T/.config" XDG_DATA_HOME="$T/.local/share" XDG_CACHE_HOME="$T/.cache"
mkdir -p "$XDG_CONFIG_HOME/gtk-3.0" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
printf '[General]\nColorScheme=BreezeLight\n' > "$XDG_CONFIG_HOME/kdeglobals"                   # config that must come back untouched
printf '[Settings]\ngtk-theme-name=Adwaita\n' > "$XDG_CONFIG_HOME/gtk-3.0/settings.ini"
snap() { (cd "$T" && find . -path ./.cache -prune -o -type f -print0 | sort -z | xargs -0 md5sum 2>/dev/null); }
snap > "$W/before"
"$ROOT/install.sh" --apply >"$W/install.log" 2>&1; echo "install exit $? ($(grep -c . "$W/install.log") lines of output)"
echo "files after install: $(snap | wc -l)  | kdeglobals ColorScheme now: $(kreadconfig5 --file kdeglobals --group General --key ColorScheme)"
"$ROOT/uninstall.sh" >"$W/uninstall.log" 2>&1; echo "uninstall exit $?"
snap > "$W/after"
if diff -q "$W/before" "$W/after" >/dev/null; then echo "CLEAN: the home folder is byte-for-byte as it was"; else echo "NOT CLEAN:"; diff "$W/before" "$W/after" | head -20; fi
echo "restored ColorScheme: $(kreadconfig5 --file kdeglobals --group General --key ColorScheme)"
rm -rf -- "${T:?}" "${W:?}"
