#!/usr/bin/env python3
"""Generate the Parallax Kvantum theme by recolouring KvMojave (a macOS-style dark theme) onto the Praxis palette.

  python3 theme/kvantum/build.py        -> theme/kvantum/Parallax/{Parallax.kvconfig, Parallax.svg}

KvMojave is GPL-3.0 (Tsu Jan); the generated theme is a derivative and stays GPL-3.0.

Mapping
  neutral greys  -> the Praxis neutrals, piecewise by luminance (ink, surface, raise ... mute ... off-white)
  blue accents   -> the single red accent at the same lightness (so pressed/hover shades keep their relationships)
  purple, other saturated hues -> the accent as well (the guide allows one accent only)
Performance: per-window translucency and window blur are switched off (they cost GPU on every Qt window);
popup/menu blur stays.
"""
import colorsys, os, re, sys

SRC = '/usr/share/Kvantum/KvMojave'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'Parallax')

# luminance (0-255) -> palette neutral, piecewise linear
STOPS = [(0x00, '#050506'), (0x1e, '#0B0B0C'), (0x26, '#111113'), (0x31, '#19191B'), (0x46, '#222226'),
         (0x5f, '#3A3A3D'), (0x8c, '#8D8D92'), (0xb0, '#C4C4C2'), (0xdc, '#ECECE9'), (0xff, '#F4F1EE')]
ACCENT_H, ACCENT_S = 355 / 360, 0.90          # #C1121F is hue ~355, high saturation


def hex2rgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def rgb2hex(c): return '#%02X%02X%02X' % tuple(max(0, min(255, round(v))) for v in c)


def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))


def neutral(lum):
    for (l0, c0), (l1, c1) in zip(STOPS, STOPS[1:]):
        if lum <= l1:
            return rgb2hex(lerp(hex2rgb(c0), hex2rgb(c1), (lum - l0) / (l1 - l0) if l1 > l0 else 0))
    return STOPS[-1][1]


def remap(hexcol):
    r, g, b = hex2rgb(hexcol)
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s < 0.18:                                           # a grey (or nearly): luminance onto the palette neutrals
        return neutral(0.2126 * r + 0.7152 * g + 0.0722 * b)
    # a coloured accent (blue, purple, ...): same lightness, red hue
    nr, ng, nb = colorsys.hsv_to_rgb(ACCENT_H, min(1, ACCENT_S * (0.6 + s)), min(1, v * 1.02))
    return rgb2hex((nr * 255, ng * 255, nb * 255))


HEX = re.compile(r'#[0-9a-fA-F]{6}\b')
HEX8 = re.compile(r'#([0-9a-fA-F]{2})([0-9a-fA-F]{6})\b')   # kvconfig also uses #AARRGGBB in places; leave alpha alone


def recolour(text):
    return HEX.sub(lambda m: remap(m.group(0)), text)


# explicit palette for the [GeneralColors] section: selection and focus are the accent, text is off-white
GENERAL = {'window.color': '#111113', 'base.color': '#0B0B0C', 'alt.base.color': '#111113', 'button.color': '#19191B',
           'light.color': '#222226', 'mid.light.color': '#1E1E21', 'dark.color': '#0B0B0C', 'mid.color': '#151517',
           'highlight.color': '#C1121F', 'inactive.highlight.color': '#3A3A3D', 'text.color': '#ECECE9',
           'window.text.color': '#ECECE9', 'button.text.color': '#ECECE9', 'disabled.text.color': '#8D8D92',
           'tooltip.base.color': '#19191B', 'tooltip.text.color': '#ECECE9', 'highlight.text.color': '#F4F1EE',
           'inactive.highlight.text.color': '#ECECE9', 'link.color': '#EF4A4A', 'link.visited.color': '#8D8D92',
           'progress.indicator.text.color': '#F4F1EE'}


def main():
    os.makedirs(OUT, exist_ok=True)
    svg = recolour(open(os.path.join(SRC, 'KvMojave.svg')).read())
    open(os.path.join(OUT, 'Parallax.svg'), 'w').write(svg)
    cfg = open(os.path.join(SRC, 'KvMojave.kvconfig')).read()
    cfg = recolour(cfg)
    cfg = cfg.replace('author=Tsu Jan', 'author=parallax (recoloured from KvMojave by Tsu Jan, GPL-3.0)')
    cfg = cfg.replace('comment=A dark theme with translucency similar to the style of macOS Mojave', 'comment=Flat dark in the Praxis palette, one red accent')
    for key, val in (('translucent_windows', 'false'), ('blurring', 'false'), ('popup_blurring', 'true')):
        cfg = re.sub(rf'^{key}=.*$', f'{key}={val}', cfg, flags=re.M)
    head, sep, rest = cfg.partition('[GeneralColors]')
    body, nxt, tail = rest.partition('\n[')                     # the section ends at the next [Header]
    for key, val in GENERAL.items():
        body = re.sub(rf'^{re.escape(key)}=.*$', f'{key}={val}', body, flags=re.M) if re.search(rf'^{re.escape(key)}=', body, re.M) else body + f'\n{key}={val}'
    cfg = head + sep + body + nxt + tail
    open(os.path.join(OUT, 'Parallax.kvconfig'), 'w').write(cfg)
    n = len(set(HEX.findall(svg)))
    print(f'wrote {OUT}  ({n} distinct colours in the svg)')


if __name__ == '__main__':
    main()
