# parallax

A dark, macOS-style desktop for Ubuntu 24.04 on **Hyprland**, in a flat palette with one red accent.
The reference design is the browser preview in `preview/`; the real desktop follows it.

> **Version 1.0 released** (2026-10-27): the first Hyprland release, used as a daily desktop. What is in it: [CHANGELOG.md](CHANGELOG.md).
> The Plasma build is kept at git tag `plasma-final`, the niri one at `niri-rice-final`. Build notes and history: [PLAN.md](PLAN.md).

## Install

```bash
sudo ./scripts/add-gcc15-ppa.sh && sudo ./scripts/hyprland-deps.sh   # once: toolchain + build deps
tools/build-hyprland.sh                                              # Hyprland, Quickshell, plugins, hyprlock into ~/.local/parallax (long)
./install.sh                                                         # per-user files, fonts, GTK theme (backs up what it replaces)
sudo ./scripts/install-root.sh                                       # GDM session entry + lock-screen PAM file
```

Optional boot splash (rebuilds the initramfs): `sudo ./scripts/install-plymouth.sh` (undo: `sudo ./scripts/uninstall-plymouth.sh`).

Then log out and choose **Parallax** from the gear icon on the GDM login screen, or from a text console (Ctrl+Alt+F3) run `parallax-tty`.
Check before installing: `tools/verify-config.sh` (Hyprland's own parser on the Lua config) and `tools/qml-smoke.sh` loads the whole shell in Quickshell on a private virtual display and drives every popover, Control Center page, Spotlight, Launchpad and Mission Control (no compositor or session is touched).
`tools/qml-shot.sh OUTDIR` renders the real shell into one 1920x1080 scene per UI state (desktop, each popover, Spotlight, Launchpad, Mission Control, splash) for side-by-side comparison with screenshots of `preview/`, which is the source of truth for layout, sizes and motion.

## Keys (Ubuntu 24.04 defaults)

| Keys | Action |
|---|---|
| Super (tap) | Overview (Mission Control); type to search |
| Super+A | Show Applications (Launchpad) |
| Alt+Tab, Super+Tab (+Shift) | Switch windows (hold, release to switch) |
| Super+S / Super+V or Super+M | Quick Settings (Control Center) / notifications + calendar |
| Super+L | Lock |
| Super+D | Hide all windows (again to bring them back) |
| Super+H | Minimise |
| Super+Up / Down | Maximise over the other tiles / back into its tile |
| Super+Left / Right, Super+Shift+Up / Down | Move the window one tile over |
| Super+Ctrl+arrows | Focus the tile beside, above or below |
| Super+F | Float a window out of the tiles (and back) |
| Super+1..9 | Nth app in the dock |
| Super+PageUp/PageDown, Ctrl+Alt+Left/Right | Previous / next workspace (+Shift moves the window) |
| Super+Shift+Left/Right | Move window to the other monitor |
| Super+E, Ctrl+Alt+T | Files, Terminal |
| Alt+F4, Alt+F10, Alt+F2 | Close, toggle maximise, run (Spotlight) |
| Ctrl+Alt+Del | Power and log-out menu |
| Print, Shift+Print, Alt+Print | Screenshot of a region, the screen, the window (to ~/Pictures/Screenshots and the clipboard) |
| Super+drag, Super+right-drag | Move (swap tiles), resize a window |
| Right-click a dock icon | Its windows, New Window, Quit (Trash: Open, Empty Trash) |

Windows tile (Hyprland's dwindle layout): each new window splits the focused one. Dialogs, password prompts and file pickers
float. Mouse and touchpad settings (speed, acceleration, natural scrolling, tap to click, ...) are read from GNOME Settings
each time the session starts.

Undo: `./uninstall.sh` and `sudo ./scripts/uninstall-root.sh`. GNOME stays as the fallback session.
Logs: `~/.local/share/parallax/log/` (`hyprland.out`, `shell.log`).

## Works with GNOME apps

The session is Hyprland, but the apps are Ubuntu's GNOME ones, so it provides what they expect from a GNOME session:

- `XDG_CURRENT_DESKTOP=Hyprland:GNOME` (Ubuntu's own session says `ubuntu:GNOME`): GNOME Settings and its panels, and any app
  that only starts or only appears under GNOME, run normally.
- `parallax-autostart` starts a polkit agent (admin password prompts), gnome-keyring, and the XDG autostart entries meant for
  every desktop (your own `~/.config/autostart` apps, snap helpers, nm-applet, ...). GNOME's own daemons (`gsd-*`) stay off
  so they do not fight the shell over media keys and power. `parallax-autostart --dry-run` lists what it would start.
- `~/.config/xdg-desktop-portal/hyprland-portals.conf` picks the GTK portal, so file pickers, Open With and dark mode work in
  snaps (Firefox), Flatpaks and GTK apps.
- Display scale is 1.25, as in the GNOME session on this laptop (`hypr/hyprland.lua`, `monitor`).

Not available: GNOME Settings' Displays page (it needs Mutter) and screen sharing (no Hyprland portal is built yet).

## Stack

| Layer | Choice |
|---|---|
| Compositor | Hyprland, built from source (not in the 24.04 repos), gcc 15 |
| Shell (bar, dock, Control Center, to-do, logo menu, launcher) | Quickshell (QML), on a user-local Qt 6.6+ |
| Genie, window motion | C++ Hyprland plugin in `plugin/` |
| Title bars | the apps' own GTK header bars, styled like the preview (`theme/gtk/overrides`) |
| Lock screen | hyprlock |
| Login | GDM (unchanged), GNOME stays as the fallback session |

## Layout

| Path | Contents |
|---|---|
| `preview/` | browser mock of the whole desktop and its motion system (the design reference) |
| `theme/` | palette, fonts, GTK theme, the recoloured MacTahoe icon theme (dock, Launchpad, Spotlight, switcher), Plymouth theme |
| `hypr/`, `shell/`, `plugin/` | Hyprland config, Quickshell UI, genie plugin |
| `assets/` | logo pack, wallpapers, boot splash page |
| `bin/` | session scripts: `parallax-session`, `-shell`, `-lock`, `-autostart`, `-shot`, `-tty` |
| `scripts/` | root-only steps: `hyprland-deps.sh`, `install-root.sh`, Plymouth |
| `tools/` | `build-hyprland.sh`, `verify-config.sh`, `qml-smoke.sh`, `qml-shot.sh`, asset generators |
| `docs/` | reports, performance results, screenshots, Praxis design guide |
