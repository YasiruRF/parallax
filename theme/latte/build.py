#!/usr/bin/env python3
"""Generate the Parallax Latte Dock layout from Latte's own default layout.

  python3 theme/latte/build.py      -> theme/latte/Parallax.layout.latte

A floating dock with hover zoom and running indicators. Shadows are off (blur and shadows cost GPU on an
always-visible surface; see docs/performance.md). Launchers that are not installed are simply ignored by Latte.
"""
import os, re
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'Parallax.layout.latte')

LAUNCHERS = ','.join('applications:' + a for a in (
    'org.gnome.Nautilus.desktop', 'firefox.desktop', 'google-chrome.desktop', 'org.gnome.Terminal.desktop',
    'code.desktop', 'org.kde.systemsettings.desktop'))

LAYOUT = f'''[ActionPlugins][1]
RightButton;NoModifier=org.kde.latte.contextmenu

[Containments][1]
activityId=
byPassWM=false
dockWindowBehavior=true
enableKWinEdges=true
formfactor=2
immutability=1
isPreferredForShortcuts=false
lastScreen=-1
layoutId=
location=4
name=Parallax Dock
onPrimary=true
plugin=org.kde.latte.containment
raiseOnActivityChange=false
raiseOnDesktopChange=false
timerHide=700
timerShow=200
viewType=0
visibility=2
wallpaperplugin=org.kde.image

[Containments][1][Applets][2]
immutability=1
plugin=org.kde.latte.plasmoid

[Containments][1][Applets][2][Configuration]
PreloadWeight=0

[Containments][1][Applets][2][Configuration][General]
isInLatteDock=true
launchers59={LAUNCHERS}

[Containments][1][ConfigDialog]
DialogHeight=600
DialogWidth=586

[Containments][1][Configuration]
PreloadWeight=0

[Containments][1][General]
advanced=false
alignment=10
alignmentUpgraded=true
appletOrder=2
configurationSticker=true
iconSize=52
maxLength=44
panelSize=30
screenEdgeMargin=8
shadowOpacity=0
shadowSize=0
shadows=None
showGlow=false
shadowsUpgraded=true
tasksUpgraded=true
titleTooltips=false
zoomLevel=22

[Containments][1][Indicator]
customType=
enabled=true
type=org.kde.latte.default

[LayoutSettings]
activities=
backgroundStyle=0
color=blue
customBackground=
customTextColor=
icon=
lastUsedActivity=
launchers=
popUpMargin=-1
preferredForShortcutsTouched=false
showInMenu=true
version=2
'''

if __name__ == '__main__':
    open(OUT, 'w').write(LAYOUT)
    print('wrote', OUT)
