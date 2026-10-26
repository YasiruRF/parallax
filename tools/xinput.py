#!/usr/bin/env python3
"""Inject keyboard and mouse input into the nested test display (needs python-xlib; no root).

  tools/xinput.py [--display :77] key Return | type "text" | move X Y | click [X Y] | drag X1 Y1 X2 Y2
"""
import sys, time
from Xlib import X, XK, display
from Xlib.ext import xtest

args = sys.argv[1:]
disp = ':77'
if args and args[0] == '--display': disp = args[1]; args = args[2:]
d = display.Display(disp)

def keycode(name):
    ks = XK.string_to_keysym(name)
    if ks == 0: raise SystemExit(f'unknown key {name}')
    return d.keysym_to_keycode(ks), ks

def press(name, shift=False):
    kc, _ = keycode(name)
    if shift: xtest.fake_input(d, X.KeyPress, d.keysym_to_keycode(XK.XK_Shift_L))
    xtest.fake_input(d, X.KeyPress, kc); xtest.fake_input(d, X.KeyRelease, kc)
    if shift: xtest.fake_input(d, X.KeyRelease, d.keysym_to_keycode(XK.XK_Shift_L))
    d.sync()

def move(x, y): xtest.fake_input(d, X.MotionNotify, x=int(x), y=int(y)); d.sync()
def button(b, down): xtest.fake_input(d, X.ButtonPress if down else X.ButtonRelease, b); d.sync()

cmd = args[0]
if cmd == 'key': press(args[1])
elif cmd == 'type':
    for ch in args[1]:
        name = {' ': 'space'}.get(ch, ch)
        press(name, shift=ch.isupper()); time.sleep(0.03)
elif cmd == 'move': move(args[1], args[2])
elif cmd == 'click':
    if len(args) >= 3: move(args[1], args[2]); time.sleep(0.05)
    button(1, True); time.sleep(0.04); button(1, False)
elif cmd == 'drag':
    move(args[1], args[2]); button(1, True)
    x1, y1, x2, y2 = map(float, args[1:5])
    for i in range(1, 21): move(x1 + (x2 - x1) * i / 20, y1 + (y2 - y1) * i / 20); time.sleep(0.02)
    button(1, False)
else: raise SystemExit(__doc__)
