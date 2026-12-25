import QtQuick
// Small, still version of the colour timeline
Item {
    id: r
    property string source
    property real at: 0
    Image { id: im; source: r.source || "image://bar/"; width: 160; height: 12; visible: false; asynchronous: true }
    ShaderEffect {
        anchors.fill: parent
        property var src: im
        property size size: Qt.size(width, height)
        property real progress: r.at
        property real hover: 0
        property real hoverOn: 0
        property real expand: 0
        property real ab0: 0
        property real ab1: 0
        fragmentShader: "../shaders/timeline.frag.qsb"
    }
}
