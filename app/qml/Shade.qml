import QtQuick
// Light falls away toward the edges so text always reads. Under the subtitles, which should stay bright.
Item {
    id: r
    property bool shown: true
    Rectangle { width: parent.width; height: 170; opacity: r.shown ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } }
        gradient: Gradient { GradientStop { position: 0; color: "#a8000000" } GradientStop { position: .45; color: "#4a000000" } GradientStop { position: 1; color: "#00000000" } } }
    Rectangle { width: parent.width; height: Math.min(300, parent.height * .6); anchors.bottom: parent.bottom; opacity: r.shown ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } }
        gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: .5; color: "#6a000000" } GradientStop { position: 1; color: "#d0000000" } } }
}
