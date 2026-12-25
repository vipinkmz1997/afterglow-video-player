import QtQuick
ShaderEffect {
    property color tint
    property var source
    fragmentShader: "../shaders/tint.frag.qsb"
}
