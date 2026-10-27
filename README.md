# parallax

A dark, macOS-style desktop for Ubuntu 24.04 on **Hyprland**, in a flat palette with one red accent.
The reference design is the browser preview in `preview/`; the real desktop follows it.

> Status: migrating from the Plasma build (git tag `plasma-final`) to Hyprland. See [PLAN.md](PLAN.md).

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
| `theme/` | palette, fonts, GTK recolour, Plymouth theme |
| `hypr/`, `shell/`, `plugin/` | Hyprland config, Quickshell UI, genie plugin |
| `assets/` | logo pack, wallpapers, boot splash page |
| `scripts/` | root-only steps: `remove-plasma.sh`, `hyprland-deps.sh` |
| `tools/` | `perf.py` benchmark, `xinput.py`, `log.sh` |
| `docs/` | reports, performance results, screenshots, Praxis design guide |

The earlier niri version is at tag `niri-rice-final`.
