import QtQuick
// Drawn at half resolution: soft by nature, so nobody can tell and the GPU stays cool.
Item {
    id: d
    property bool moving: visible && win.active
    ShaderEffect {
        id: sky
        width: Math.ceil(d.width / 2); height: Math.ceil(d.height / 2)
        transformOrigin: Item.TopLeft
        scale: 2
        property real t: 0
        property real aspect: width / Math.max(1, height)
        property real sun: Math.min(1.6, aspect * .55) * 3
        fragmentShader: "../shaders/dusk.frag.qsb"
        layer.enabled: true; layer.smooth: true
        NumberAnimation on t { from: 0; to: 3600; duration: 3600000; loops: Animation.Infinite; paused: !d.moving }
    }
}
