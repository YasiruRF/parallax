# parallax

A macOS-style desktop for Ubuntu 22.04, built on KDE Plasma 5.24 and Latte Dock, painted in a flat dark
palette with a single red accent.

> Work in progress. See [PLAN.md](PLAN.md) for the design decisions, palette and build phases.

## Layout

| Path | Contents |
|---|---|
| `theme/` | Colour scheme, Kvantum theme, Plasma look-and-feel, GTK theme, fonts |
| `dock/` | Latte Dock layout |
| `assets/` | Logo and wallpapers |
| `docs/` | Design guide and notes |
| `packaging/` | `.deb` build |
| `install.sh` / `uninstall.sh` | Per-user setup and full removal |

## Status

Planning. Nothing is installable yet.

## Previous approach

An earlier niri-based version (a fork of cosmoduck-niri) was dropped for lag and reliability problems.
It is preserved at the git tag `niri-rice-final`.
