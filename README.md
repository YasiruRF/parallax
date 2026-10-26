# parallax

A dark, macOS-style desktop for Ubuntu 22.04 on KDE Plasma 5.24, in a flat palette with one red accent.
This repository holds the **theme** (colour scheme, Plasma theme, Qt and GTK styles, window decoration with traffic lights,
lock screen, boot splash, dock layout), a **browser preview** of the whole design, and the tools used to build and test them.

> Status: working in a sandboxed Plasma session; not yet run on a real login. Read [docs/OVERNIGHT-REPORT.md](docs/OVERNIGHT-REPORT.md) first.

## Try it

```bash
./preview/serve.sh                      # the browser preview: http://127.0.0.1:8000/preview/
packaging/build-deb.sh                  # builds dist/parallax-desktop_0.1.0_all.deb (no root needed)
sudo ./scripts/morning.sh               # installs it and cleans up the old niri package's leftovers
parallax-apply                          # as your own user: switch your Plasma profile (backs up what it changes)
parallax-restore                        # undo; or just choose the Ubuntu session at login, GNOME is never touched
```

## Layout

| Path | Contents |
|---|---|
| `theme/` | generators and sources: `plasma/`, `kvantum/`, `aurorae/`, `gtk/`, `look-and-feel/`, `latte/`, `layout/`, `plymouth/`, `colors/`, `fonts/` |
| `preview/` | browser mock of the desktop: bar, dock, windows, Mission Control, genie, boot, shake-to-find pointer. `motion.js` is its motion system |
| `assets/` | logo pack (SVG + PNG sizes), wallpapers, boot splash page |
| `packaging/`, `scripts/` | `.deb` builder; the root-only morning script |
| `tools/` | `perf.py` benchmark, `nested-plasma.sh` sandbox session, `xinput.py`, `roundtrip-test.sh`, `log.sh` |
| `docs/` | report, plan, performance results, log, screenshots |
| `install.sh`, `uninstall.sh` | per-user install with a manifest; uninstall restores every config it changed |

## Safety

- The package changes nothing for any user until they run `parallax-apply`, and `parallax-restore` puts it back.
- `tools/roundtrip-test.sh` proves install plus uninstall leaves a home folder byte-for-byte unchanged.
- A previous niri-based version of this repo is preserved at the git tag `niri-rice-final`.
