#!/usr/bin/env python3
"""Generate the Parallax window decoration (Aurorae SVG theme): rounded titlebar, traffic-light buttons.

  python3 theme/aurorae/build.py        -> theme/aurorae/parallax/

Layout (px): titlebar 38, side borders 1 (a hairline), bottom strip 14. KWin 5.24 cannot clip an application's
content to a rounded rectangle, so the outline is rounded where the decoration itself owns the pixels: the two
top corners (in the titlebar) and the two bottom corners (in the bottom strip). Buttons are 12 px circles on the
left: close, minimise, maximise, with their glyph shown on hover.
"""
import os, shutil

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parallax')
R, T, B = 14, 38, 14                       # corner radius, titlebar height, bottom strip height
W, H = 2 * R + 1, T + 1 + B                # source svg size: two corners and a 1 px stretchable middle
EDGE = '#2B2B2E'                           # hairline, white at ~14% over ink, as a solid so it never depends on what is behind
TITLE_ACTIVE, TITLE_INACTIVE, BODY = '#19191B', '#131315', '#111113'


def piece(pid, x, y, w, h, fill, body):
    return f'<g id="{pid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" fill-opacity="0"/>{body}</g>'


def frame(prefix, title):
    """All nine pieces for one state (active or inactive)."""
    p = prefix; r = R; hl = 0.5
    parts = [
        # top row (titlebar): rounded corners, hairline on the outside
        piece(f'{p}-topleft', 0, 0, r, T, title,
              f'<path d="M0,{T} V{r} A{r},{r} 0 0 1 {r},0 V{T} Z" fill="{title}"/>'
              f'<path d="M{hl},{T} V{r} A{r - hl},{r - hl} 0 0 1 {r},{hl}" fill="none" stroke="{EDGE}"/>'),
        piece(f'{p}-top', r, 0, 1, T, title, f'<rect x="{r}" y="0" width="1" height="{T}" fill="{title}"/><path d="M{r},{hl} H{r + 1}" stroke="{EDGE}"/>'),
        piece(f'{p}-topright', r + 1, 0, r, T, title,
              f'<path d="M{r + 1},0 A{r},{r} 0 0 1 {W},{r} V{T} H{r + 1} Z" fill="{title}"/>'
              f'<path d="M{r + 1},{hl} A{r - hl},{r - hl} 0 0 1 {W - hl},{r} V{T}" fill="none" stroke="{EDGE}"/>'),
        # sides: the 1 px border is the hairline itself
        piece(f'{p}-left', 0, T, 1, 1, EDGE, f'<rect x="0" y="{T}" width="1" height="1" fill="{EDGE}"/>'),
        piece(f'{p}-right', W - 1, T, 1, 1, EDGE, f'<rect x="{W - 1}" y="{T}" width="1" height="1" fill="{EDGE}"/>'),
        # bottom strip: rounded corners
        piece(f'{p}-bottomleft', 0, T + 1, r, B, BODY,
              f'<path d="M0,{T + 1} V{T + 1 + B - r} A{r},{r} 0 0 0 {r},{T + 1 + B} V{T + 1} Z" fill="{BODY}"/>'
              f'<path d="M{hl},{T + 1} V{T + 1 + B - r} A{r - hl},{r - hl} 0 0 0 {r},{T + 1 + B - hl}" fill="none" stroke="{EDGE}"/>'),
        piece(f'{p}-bottom', r, T + 1, 1, B, BODY, f'<rect x="{r}" y="{T + 1}" width="1" height="{B}" fill="{BODY}"/><path d="M{r},{T + 1 + B - hl} H{r + 1}" stroke="{EDGE}"/>'),
        piece(f'{p}-bottomright', r + 1, T + 1, r, B, BODY,
              f'<path d="M{W},{T + 1} V{T + 1 + B - r} A{r},{r} 0 0 1 {r + 1},{T + 1 + B} V{T + 1} Z" fill="{BODY}"/>'
              f'<path d="M{W - hl},{T + 1} V{T + 1 + B - r} A{r - hl},{r - hl} 0 0 1 {r + 1},{T + 1 + B - hl}" fill="none" stroke="{EDGE}"/>'),
    ]
    return ''.join(parts)


def decoration_svg():
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'{frame("decoration", TITLE_ACTIVE)}{frame("decoration-inactive", TITLE_INACTIVE)}</svg>\n')


# ---- buttons: 12 px circles; each state is an element named <state>-center ----
GLYPH = {
    'close':    '<path d="M3.8,3.8 L8.2,8.2 M8.2,3.8 L3.8,8.2" stroke="#4D0000" stroke-width="1.3" stroke-linecap="round"/>',
    'minimize': '<path d="M3.4,6 H8.6" stroke="#5C3D00" stroke-width="1.3" stroke-linecap="round"/>',
    'maximize': '<path d="M6,3.4 V8.6 M3.4,6 H8.6" stroke="#0A4D14" stroke-width="1.3" stroke-linecap="round"/>',
    'restore':  '<path d="M4,4 H8 V8" fill="none" stroke="#0A4D14" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>',
}
COLOUR = {'close': '#FF5F57', 'minimize': '#FEBC2E', 'maximize': '#28C840', 'restore': '#28C840'}
PRESSED = {'close': '#BF4943', 'minimize': '#BE8D22', 'maximize': '#1F9630', 'restore': '#1F9630'}
GREY, GREY_HOVER, GREY_OFF = '#3A3A3D', '#5A5A5E', '#2A2A2D'


def circle(c): return f'<circle cx="6" cy="6" r="6" fill="{c}"/>'


def button_svg(name):
    base = COLOUR.get(name, GREY)
    hover_bg = base if name in COLOUR else GREY_HOVER
    glyph = GLYPH.get(name, '')
    pressed = PRESSED.get(name, '#4A4A4E')
    states = {
        'active': circle(base), 'hover': circle(hover_bg) + glyph, 'pressed': circle(pressed) + glyph,
        'inactive': circle(GREY), 'hover-inactive': circle(hover_bg) + glyph, 'pressed-inactive': circle(pressed) + glyph,
        'deactivated': circle(GREY_OFF), 'deactivated-inactive': circle(GREY_OFF),
    }
    body = ''.join(f'<g id="{s}-center"><rect width="12" height="12" fill="#000" fill-opacity="0"/>{b}</g>' for s, b in states.items())
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 12 12">{body}</svg>\n'


RC = f'''[General]
Name=Parallax
Comment=Rounded titlebar with traffic-light buttons, Praxis palette
AnimationTime=150
ActiveTextColor=#ECECE9
InactiveTextColor=#8D8D92
ActiveTextShadowColor=#00000000
InactiveTextShadowColor=#00000000
TitleAlignment=Center

[Layout]
BorderLeft=1
BorderRight=1
BorderBottom={B}
TitleEdgeTop=0
TitleEdgeBottom=0
TitleEdgeLeft=14
TitleEdgeRight=14
TitleEdgeTopMaximized=0
TitleEdgeLeftMaximized=14
TitleEdgeRightMaximized=14
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight={T}
ButtonWidth=12
ButtonHeight=12
ButtonSpacing=8
ButtonMarginTop={(T - 12) // 2}
ExplicitButtonSpacer=8
PaddingTop=0
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
'''

META = '''[Desktop Entry]
Name=Parallax
Comment=Rounded titlebar with traffic-light buttons
X-KDE-PluginInfo-Author=parallax
X-KDE-PluginInfo-Name=parallax
X-KDE-PluginInfo-Version=0.1.0
X-KDE-PluginInfo-License=GPL-3.0
X-KDE-PluginInfo-Category=Decoration
'''


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    open(os.path.join(OUT, 'decoration.svg'), 'w').write(decoration_svg())
    for name in ('close', 'minimize', 'maximize', 'restore', 'alldesktops', 'keepabove', 'keepbelow', 'shade', 'help'):
        open(os.path.join(OUT, f'{name}.svg'), 'w').write(button_svg(name))
    open(os.path.join(OUT, 'parallaxrc'), 'w').write(RC)
    open(os.path.join(OUT, 'metadata.desktop'), 'w').write(META)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
