/*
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
