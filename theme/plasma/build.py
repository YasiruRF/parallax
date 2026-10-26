#!/usr/bin/env python3
"""Generate the parallax Plasma desktop theme (rounded glass frames in the Praxis palette).

  python3 theme/plasma/build.py            -> theme/plasma/parallax/

Plasma draws panels, popups and tooltips from nine-patch SVGs: eight border/corner elements and a centre
(`topleft`, `top`, `topright`, `left`, `center`, `right`, `bottomleft`, `bottom`, `bottomright`) plus margin
hints. Fill comes from the theme's `colors` file through the `ColorScheme-Background` class, so changing the
palette only means editing `colors`. Here every frame is a rounded rectangle with a hairline border; the radius
is a parameter per frame.
"""
import gzip, os, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'parallax')

STYLE = '''<style type="text/css" id="current-color-scheme">
 .ColorScheme-Background { color:#111113; fill:currentColor; }
 .ColorScheme-Text { color:#ECECE9; fill:currentColor; }
</style>'''


def frame(radius, alpha, border=1.0, margin=None, inset=0):
    """Nine-patch rounded frame. Returns SVG text."""
    r = radius
    size = 2 * r + 1                       # corners r, 1 px stretchable middle
    m = margin if margin is not None else max(6, r // 2)
    a = alpha

    def piece(pid, x, y, w, h, body):
        # each id carries its own drawing; the transparent rect pins the element's bounds
        return (f'<g id="{pid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#000" fill-opacity="0"/>{body}</g>')

    def fill(d):  return f'<path class="ColorScheme-Background" fill-opacity="{a}" d="{d}"/>'
    def line(d):  return f'<path class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-opacity=".14" stroke-width="{border}" d="{d}"/>'
    h = border / 2
    parts = []
    # corners: quarter discs with a hairline arc (centre of each arc is the inner corner of the patch)
    parts.append(piece('topleft', 0, 0, r, r,
        fill(f'M0,{r} A{r},{r} 0 0 1 {r},0 L{r},{r} Z') + line(f'M{h},{r} A{r - h},{r - h} 0 0 1 {r},{h}')))
    parts.append(piece('topright', r + 1, 0, r, r,
        fill(f'M{r + 1},0 A{r},{r} 0 0 1 {size},{r} L{r + 1},{r} Z') + line(f'M{r + 1},{h} A{r - h},{r - h} 0 0 1 {size - h},{r}')))
    parts.append(piece('bottomleft', 0, r + 1, r, r,
        fill(f'M0,{r + 1} A{r},{r} 0 0 0 {r},{size} L{r},{r + 1} Z') + line(f'M{h},{r + 1} A{r - h},{r - h} 0 0 0 {r},{size - h}')))
    parts.append(piece('bottomright', r + 1, r + 1, r, r,
        fill(f'M{size},{r + 1} A{r},{r} 0 0 1 {r + 1},{size} L{r + 1},{r + 1} Z') + line(f'M{size - h},{r + 1} A{r - h},{r - h} 0 0 1 {r + 1},{size - h}')))
    # edges and centre
    parts.append(piece('top', r, 0, 1, r, fill(f'M{r},0H{r + 1}V{r}H{r}Z') + line(f'M{r},{h}H{r + 1}')))
    parts.append(piece('bottom', r, r + 1, 1, r, fill(f'M{r},{r + 1}H{r + 1}V{size}H{r}Z') + line(f'M{r},{size - h}H{r + 1}')))
    parts.append(piece('left', 0, r, r, 1, fill(f'M0,{r}H{r}V{r + 1}H0Z') + line(f'M{h},{r}V{r + 1}')))
    parts.append(piece('right', r + 1, r, r, 1, fill(f'M{r + 1},{r}H{size}V{r + 1}H{r + 1}Z') + line(f'M{size - h},{r}V{r + 1}')))
    parts.append(piece('center', r, r, 1, 1, fill(f'M{r},{r}H{r + 1}V{r + 1}H{r}Z')))
    hints = ''.join(f'<rect id="hint-{s}-margin" x="0" y="0" width="{m if s in ("left", "right") else 1}" height="{m if s in ("top", "bottom") else 1}" fill="none"/>'
                    for s in ('top', 'bottom', 'left', 'right'))
    if inset:
        hints += ''.join(f'<rect id="hint-{s}-inset" x="0" y="0" width="{inset if s in ("left", "right") else 1}" height="{inset if s in ("top", "bottom") else 1}" fill="none"/>'
                         for s in ('top', 'bottom', 'left', 'right'))
    hints += '<rect id="hint-stretch-borders" x="0" y="0" width="1" height="1" fill="none"/>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
            f'<defs>{STYLE}</defs>{"".join(parts)}{hints}</svg>\n')


def write(rel, svg):
    path = os.path.join(OUT, rel + 'z')     # .svgz
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with gzip.open(path, 'wb') as f:
        f.write(svg.encode())


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    # popups and dialogs: big radius, mostly opaque
    write('dialogs/background.svg', frame(18, 0.94))
    write('widgets/tooltip.svg', frame(10, 0.96, margin=7))
    # panels: pill-like, glassy
    write('widgets/panel-background.svg', frame(11, 0.88, margin=4))
    write('widgets/background.svg', frame(14, 0.92, margin=10))
    write('translucent/dialogs/background.svg', frame(18, 0.86))
    write('translucent/widgets/panel-background.svg', frame(11, 0.78, margin=4))
    write('opaque/dialogs/background.svg', frame(18, 1.0))
    write('opaque/widgets/panel-background.svg', frame(11, 1.0, margin=4))
    # colours come from the shared Parallax Dark scheme
    shutil.copy(os.path.join(HERE, '..', 'colors', 'ParallaxDark.colors'), os.path.join(OUT, 'colors'))
    with open(os.path.join(OUT, 'metadata.desktop'), 'w') as f:
        f.write('''[Desktop Entry]
Name=Parallax
Comment=Flat dark glass in the Praxis palette
X-KDE-PluginInfo-Author=parallax
X-KDE-PluginInfo-Name=parallax
X-KDE-PluginInfo-Version=0.1.0
X-KDE-PluginInfo-License=GPL-3.0
X-KDE-PluginInfo-EnabledByDefault=true
X-Plasma-API=5.0

[ContrastEffect]
enabled=true
contrast=0.12
intensity=1.05
saturation=1.1

[AdaptiveTransparency]
enabled=true
''')
    print('wrote', OUT)


if __name__ == '__main__':
    main()
