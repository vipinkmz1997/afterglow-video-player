import QtQuick
// A pane of glass lit by whatever is on screen behind it.
ShaderEffect {
    id: g
    property var src: win.glow
    property real radius: 20
    property real dim: .42
    property real rx: 0
    property real ry: 0
    property vector4d region: Qt.vector4d(rx / win.width, ry / win.height, width / win.width, height / win.height)
    property size size: Qt.size(width, height)
    fragmentShader: "../shaders/glass.frag.qsb"
}
