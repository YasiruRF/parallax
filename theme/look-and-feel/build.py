#!/usr/bin/env python3
"""Generate the Parallax look-and-feel package (org.parallax.desktop): defaults, lock screen, boot splash.

  python3 theme/look-and-feel/build.py     -> theme/look-and-feel/org.parallax.desktop/

Lock screen: Breeze's lock screen is copied unchanged (its authentication, session and keyboard logic are the
parts that must keep working) and only the clock is restyled: Barlow Condensed for the time, Geist Mono for the
date, matching the design guide. The wallpaper comes from kscreenlockerrc (set by theme/apply.sh).
Splash: a small QML scene (mark, wordmark, thin red progress line) driven by KSplash's `stage` property.
Breeze is (c) the KDE Visual Design Group, LGPL-2.0-or-later / GPL-2.0-or-later; this derivative is GPL-3.0.
"""
import json, os, re, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(HERE, 'org.parallax.desktop')
BREEZE = '/usr/share/plasma/look-and-feel/org.kde.breeze.desktop/contents'

METADATA = {
    "KPlugin": {
        "Authors": [{"Name": "parallax"}],
        "Category": "",
        "Description": "Flat dark glass in the Praxis palette with a red accent",
        "Id": "org.parallax.desktop",
        "License": "GPL-3.0",
        "Name": "Parallax",
        "ServiceTypes": ["Plasma/LookAndFeel"],
        "Version": "0.1.0",
    },
    "X-Plasma-APIVersion": "2",
}

DEFAULTS = '''[kdeglobals][KDE]
widgetStyle=kvantum

[kdeglobals][General]
ColorScheme=ParallaxDark

[kdeglobals][Icons]
Theme=breeze-dark

[plasmarc][Theme]
name=parallax

[Wallpaper]
Image=parallax

[kwinrc][org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__parallax

[kscreenlockerrc][Greeter]
Theme=org.parallax.desktop

[KSplash]
Theme=org.parallax.desktop
'''

CLOCK = '''/*
    Parallax lock screen clock. Derived from Breeze's Clock.qml (David Edmundson, LGPL-2.0-or-later).
    Time in Barlow Condensed ExtraBold, date in Geist Mono caps, per the design guide.
*/
import QtQuick 2.8
import QtQuick.Layouts 1.1
import QtQuick.Controls 2.5 as QQC2
import org.kde.plasma.core 2.0 as PlasmaCore

ColumnLayout {
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    spacing: 4

    QQC2.Label {
        text: Qt.formatTime(timeSource.data["Local"]["DateTime"], "hh:mm")
        color: PlasmaCore.ColorScope.textColor
        style: softwareRendering ? Text.Outline : Text.Normal
        styleColor: softwareRendering ? PlasmaCore.ColorScope.backgroundColor : "transparent"
        font.family: "Barlow Condensed"
        font.weight: Font.ExtraBold
        font.pixelSize: 168
        Layout.alignment: Qt.AlignHCenter
    }
    QQC2.Label {
        text: Qt.formatDate(timeSource.data["Local"]["DateTime"], "dddd, d MMMM")
        color: "#8D8D92"
        style: softwareRendering ? Text.Outline : Text.Normal
        styleColor: softwareRendering ? PlasmaCore.ColorScope.backgroundColor : "transparent"
        font.family: "Geist Mono"
        font.pixelSize: 15
        font.letterSpacing: 2
        font.capitalization: Font.AllUppercase
        Layout.alignment: Qt.AlignHCenter
    }
    PlasmaCore.DataSource {
        id: timeSource
        engine: "time"
        connectedSources: ["Local"]
        interval: 1000
    }
}
'''

SPLASH = '''/*
    Parallax boot splash for KSplash. `stage` runs 0..6 as the session starts; the red line follows it.
*/
import QtQuick 2.5

Rectangle {
    id: root
    color: "#0B0B0C"
    property int stage

    onStageChanged: {
        if (stage === 1) intro.start()
        if (stage === 6) outro.start()
    }

    Image {
        id: mark
        source: "images/mark.svg"
        sourceSize.width: 260
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.5 - height * 0.9
        opacity: 0
        scale: 0.96
    }
    Image {
        id: word
        source: "images/wordmark.svg"
        sourceSize.width: 420
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: mark.bottom
        anchors.topMargin: 30
        opacity: 0
    }
    Rectangle {                      // progress track
        id: track
        width: 420; height: 2
        radius: 1
        color: "#2B2B2E"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: word.bottom
        anchors.topMargin: 36
        opacity: 0
        Rectangle {
            height: parent.height; radius: 1
            color: "#C1121F"
            width: parent.width * Math.min(1, root.stage / 6)
            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }
    }

    ParallelAnimation {
        id: intro
        NumberAnimation { target: mark; property: "opacity"; to: 1; duration: 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: mark; property: "scale"; to: 1; duration: 700; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 250 }
            ParallelAnimation {
                NumberAnimation { target: word; property: "opacity"; to: 1; duration: 500 }
                NumberAnimation { target: track; property: "opacity"; to: 1; duration: 500 }
            }
        }
    }
    NumberAnimation { id: outro; target: root; property: "opacity"; to: 0; duration: 500; easing.type: Easing.InCubic }
}
'''


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    c = os.path.join(OUT, 'contents')
    os.makedirs(c)
    # the working lock screen and its components, copied from Breeze
    for d in ('lockscreen', 'components', 'osd'):
        shutil.copytree(os.path.join(BREEZE, d), os.path.join(c, d))
    open(os.path.join(c, 'components', 'Clock.qml'), 'w').write(CLOCK)
    # splash
    os.makedirs(os.path.join(c, 'splash', 'images'))
    open(os.path.join(c, 'splash', 'Splash.qml'), 'w').write(SPLASH)
    for n in ('mark', 'wordmark'):
        shutil.copy(os.path.join(REPO, 'assets', 'logo', n + '.svg'), os.path.join(c, 'splash', 'images', n + '.svg'))
    os.makedirs(os.path.join(c, 'layouts'))
    shutil.copy(os.path.join(REPO, 'theme', 'layout', 'top-bar.js'), os.path.join(c, 'layouts', 'org.kde.plasma.desktop-layout.js'))
    open(os.path.join(c, 'defaults'), 'w').write(DEFAULTS)
    json.dump(METADATA, open(os.path.join(OUT, 'metadata.json'), 'w'), indent=2)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
