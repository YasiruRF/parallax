# Overnight build log

Notes written as I work, newest last. Nothing here needs sudo; anything that does is queued in `scripts/morning.sh` (not run).

Rules for this run: no sudo, nothing written to the real `~/.config` or the GNOME session; Plasma is tested in a nested session with a throwaway HOME;
questions I could not ask are answered with my recommended default and listed in the final report.

| time | note |
|---|---|
| 04:06 | Run started. Suspend inhibitor taken (idle+sleep). Preview perf baseline recorded earlier; culprit found: per-frame custom property on dock icons (style 413 ms -> ~130 ms when written directly on the tooltip). |
| 04:07 | PLAN.md updated with the overnight plan, machine findings (no /etc/pam.d/kde, no Shake Cursor in 5.24) and defaults. perf.py and log.sh added. |
| 04:07 | Wallpaper rebuilt from the vector logo (assets/wallpapers/parallax-ink.webp, 11.8 KB, was 1.1 MB PNG baked with the old raster logo). Logo menu footer: MADE BY + Praxis logo/wordmark linking to praxiscompetitive.site. |
