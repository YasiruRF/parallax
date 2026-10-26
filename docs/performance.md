# Preview performance

Measured with `tools/perf.py` (headless Chromium, software rendering, 1440x820, same scripted interactions every run).
Headless rasterises on the CPU, so absolute times are pessimistic and noisy; decisions below use medians of 3 to 4 runs.

## Before and after

| Metric | Baseline | Now |
|---|---|---|
| Page weight (8 to 10 requests) | 634 KB | **198 KB** |
| Fonts (Geist, Geist Mono, Barlow Condensed) | 497 KB TTF | **82 KB** WOFF2, Latin subset, variable axes kept |
| Wallpaper | 1.1 MB PNG | **11.8 KB** WebP, rendered from the vector logo |
| Blurred layers visible at idle | 5 | **0** |
| Animations running at idle | 2 | **0** |
| Idle style recalcs in 3 s | 189 | **0** |
| Dock sweep: frames over 20 ms | 26 | **0** (p95 33 ms to 17 ms) |
| Dock sweep: style time | 387 ms | **151 ms** |
| Window drag: frames over 20 ms | 12 | **2** |
| Desktop swipe: frames over 20 ms | 15 | **3** |
| Genie: p95 / worst frame | 83 / 117 ms | **50 / 92 ms** |
| Mission Control: worst frame | 200 ms | **67 ms** |

## What was found and what fixed it

| Finding | Evidence | Fix |
|---|---|---|
| A per-frame CSS custom property on each dock icon (for tooltip counter-scaling) invalidated every descendant | style time 413 ms with it, 87 ms without | write the tooltip scale directly, only on the hovered icon, and only when a value changed |
| Terminal cursor blink ran forever, even unfocused | 189 recalcs per 3 s at idle | blink only while the window is focused |
| Finished dock entrance animation stayed attached | an animation object at idle | cleared on `animationend` |
| Always-visible backdrop blurs (bar pills, dock, banner, 7 tooltips) | dock sweep frames over 20 ms: 18 to 0; window drag 17 to 1 | removed, slightly more opaque instead |
| Full-screen blur on the Mission Control backdrop | worst frame 200 ms to 67 ms | plain dark overlay |
| 40 genie strips | p95 83 ms; 28 strips p95 50 ms, still a smooth curve | 28 |
| Mission Control layout read sizes while writing transforms | one forced layout per window | read all, then write |
| Fonts as full TTFs | 497 KB | WOFF2 subset, preloaded |

## Tried and rejected (no measurable gain)

- Lighter box shadows.
- Removing the `:has()` hover rule.
- Removing blur from full-screen overlays other than Mission Control.
- `will-change` on windows during Mission Control (extra layers, no gain).

## Rules going forward

- Never write a CSS custom property per frame; write the property you need on the element that needs it.
- No infinite animation on anything that is not visible and focused.
- Blur only on things that exist briefly (menus, popovers, overlays), never on always-visible chrome.
- Re-run `tools/perf.py` after any change to the dock, popovers or window motion and compare with the table above.
