#!/usr/bin/env bash
# Run a throwaway Plasma X11 session inside Xvfb so the theme can be tested and screenshotted without touching
# the real desktop. Everything lives under $ROOT (its own HOME, runtime dir, D-Bus session); nothing is written
# to your real ~/.config. Needs no root.
#
#   tools/nested-plasma.sh start     start Xvfb + Plasma (returns when the desktop is up or after a timeout)
#   tools/nested-plasma.sh shot F    save a screenshot of the nested screen to F
#   tools/nested-plasma.sh run CMD   run a command inside the nested session (same HOME, bus and display)
#   tools/nested-plasma.sh stop      kill everything that was started
#   tools/nested-plasma.sh env       print the environment (eval it to work inside the session by hand)
set -uo pipefail
ROOT=${PARALLAX_TEST_ROOT:-/tmp/parallax-nested}
D=${PARALLAX_TEST_DISPLAY:-:77}
SIZE=${PARALLAX_TEST_SIZE:-1920x1080x24}
PIDS=$ROOT/pids
setup_env() {
  export HOME=$ROOT/home XDG_RUNTIME_DIR=$ROOT/run DISPLAY=$D
  export XDG_CONFIG_HOME=$HOME/.config XDG_DATA_HOME=$HOME/.local/share XDG_CACHE_HOME=$HOME/.cache XDG_STATE_HOME=$HOME/.local/state
  export XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE XDG_SESSION_TYPE=x11 KDE_FULL_SESSION=true KDE_SESSION_VERSION=5
  export LIBGL_ALWAYS_SOFTWARE=1 QT_QPA_PLATFORM=xcb
  mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"; chmod 700 "$XDG_RUNTIME_DIR"
}
case "${1:-}" in
  env) setup_env; env | grep -E '^(HOME|XDG_|DISPLAY|KDE_|LIBGL|QT_QPA)' ;;
  start)
    setup_env; : > "$PIDS"
    # a plain-text file with the bus address lets other commands join the same session bus
    setsid Xvfb "$D" -screen 0 "$SIZE" +extension GLX +extension RENDER +extension COMPOSITE -noreset >"$ROOT/xvfb.log" 2>&1 & echo $! >> "$PIDS"
    for i in $(seq 1 20); do [ -e "/tmp/.X11-unix/X${D#:}" ] && break; sleep 0.5; done
    setsid dbus-run-session -- bash -c 'echo "$DBUS_SESSION_BUS_ADDRESS" > "$XDG_RUNTIME_DIR/bus-address"; exec startplasma-x11' >"$ROOT/plasma.log" 2>&1 & echo $! >> "$PIDS"
    for i in $(seq 1 60); do
      if [ -f "$XDG_RUNTIME_DIR/bus-address" ] && pgrep -u "$USER" -x plasmashell >/dev/null 2>&1; then echo "plasmashell is up after ~$((i*2))s"; exit 0; fi
      sleep 2
    done
    echo "timed out waiting for plasmashell (see $ROOT/plasma.log)"; exit 1 ;;
  shot) setup_env; import -display "$D" -window root "$2" && echo "saved $2" ;;
  run)  setup_env; shift; export DBUS_SESSION_BUS_ADDRESS=$(cat "$XDG_RUNTIME_DIR/bus-address"); exec "$@" ;;
  stop)
    setup_env
    if [ -f "$XDG_RUNTIME_DIR/bus-address" ]; then
      export DBUS_SESSION_BUS_ADDRESS=$(cat "$XDG_RUNTIME_DIR/bus-address")
      qdbus org.kde.ksmserver /KSMServer logout 0 0 0 >/dev/null 2>&1 || true
    fi
    for p in $(tac "$PIDS" 2>/dev/null); do kill -TERM -- "-$p" 2>/dev/null || kill -TERM "$p" 2>/dev/null || true; done
    sleep 2
    for p in $(tac "$PIDS" 2>/dev/null); do kill -KILL -- "-$p" 2>/dev/null || true; done
    # anything of ours still bound to the nested display
    for pid in $(pgrep -u "$USER" -f "Xvfb $D" 2>/dev/null); do kill -KILL "$pid" 2>/dev/null || true; done
    rm -f "$XDG_RUNTIME_DIR/bus-address" "$PIDS"; echo stopped ;;
  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
