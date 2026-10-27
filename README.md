# parallax

A dark, macOS-style desktop for Ubuntu 24.04 on **Hyprland**, in a flat palette with one red accent.
The reference design is the browser preview in `preview/`; the real desktop follows it.

> Status: migrating from the Plasma build (git tag `plasma-final`) to Hyprland. See [PLAN.md](PLAN.md).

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
Undo: `./uninstall.sh` and `sudo ./scripts/uninstall-root.sh`. GNOME stays as the fallback session.
Logs: `~/.local/share/parallax/log/` (`hyprland.out`, `shell.log`).

## Stack

| Layer | Choice |
|---|---|
| Compositor | Hyprland, built from source (not in the 24.04 repos), gcc 15 |
| Shell (bar, dock, Control Center, to-do, logo menu, launcher) | Quickshell (QML), on a user-local Qt 6.6+ |
| Genie, window motion | C++ Hyprland plugin in `plugin/` |
| Lock screen | hyprlock |
| Login | GDM (unchanged), GNOME stays as the fallback session |

## Layout

| Path | Contents |
|---|---|
| `preview/` | browser mock of the whole desktop and its motion system (the design reference) |
| `theme/` | palette, fonts, GTK and icon recolours (MacTahoe), Plymouth theme |
| `hypr/`, `shell/`, `plugin/` | Hyprland config, Quickshell UI, genie plugin |
| `assets/` | logo pack, wallpapers, boot splash page |
| `scripts/` | root-only steps: `remove-plasma.sh`, `hyprland-deps.sh` |
| `tools/` | `perf.py` benchmark, `xinput.py`, `log.sh` |
| `docs/` | reports, performance results, screenshots, Praxis design guide |

The earlier niri version is at tag `niri-rice-final`.
