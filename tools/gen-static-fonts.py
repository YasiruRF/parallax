#!/usr/bin/env python3
"""Cut static weights from the variable Geist / Geist Mono (OFL) into theme/fonts/static/.
Qt picks a weight from a variable font poorly (it synthesises bold from the default instance), so the shell
installs these named instances instead. Needs fontTools:  python3 -m pip install fonttools"""
import os
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
here = os.path.dirname(os.path.abspath(__file__))
fonts = os.path.join(here, "../theme/fonts"); out = os.path.join(fonts, "static"); os.makedirs(out, exist_ok=True)
W = {400: "Regular", 500: "Medium", 600: "SemiBold", 700: "Bold"}
for fam, file in (("Geist", "Geist[wght].ttf"), ("Geist Mono", "GeistMono[wght].ttf")):
    for w, style in W.items():
        f = instantiateVariableFont(TTFont(os.path.join(fonts, file)), {"wght": w}, updateFontNames=True)
        name = f["name"]
        # family stays "Geist" / "Geist Mono"; style and weight class tell the weights apart
        for rec in list(name.names):
            if rec.nameID in (1, 16): rec.string = fam
            if rec.nameID in (2, 17): rec.string = style
            if rec.nameID == 4: rec.string = f"{fam} {style}"
            if rec.nameID == 6: rec.string = f"{fam.replace(' ', '')}-{style}"
        f["OS/2"].usWeightClass = w
        f["OS/2"].fsSelection = (f["OS/2"].fsSelection & ~0b1100001) | (0b100000 if w == 700 else 0b1000000 if w == 400 else 0)
        f["head"].macStyle = 1 if w == 700 else 0
        p = os.path.join(out, f"{fam.replace(' ', '')}-{style}.ttf"); f.save(p); print(p)
