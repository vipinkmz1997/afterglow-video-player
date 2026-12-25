import QtQuick
// The film as a strip of its own colours. Hover to open it up, drag to scrub.
Item {
    id: r
    property bool active: hov.hovered || drag.active
    property real hoverX: 0
    readonly property real hoverT: Math.max(0, Math.min(1, hoverX / width)) * p.dur
    property bool scrubbing: drag.active
    property real scrubT: 0
    readonly property real shown: p.dur > 0 ? (scrubbing ? scrubT : smooth) / p.dur : 0
    property real smooth: p.pos
    // Ten position updates a second become one continuous glide.
    Behavior on smooth { enabled: !r.scrubbing && !p.pause && Math.abs(p.pos - r.smooth) < 1.5; NumberAnimation { duration: 130 } }
    height: 44

    Image { id: strip; source: p.bar; width: 160; height: 12; retainWhileLoading: true; cache: false; visible: false }
    ShaderEffect {
        id: bar
        property var src: strip
        property size size: Qt.size(width, height)
        property real progress: r.shown
        property real hover: r.hoverX / Math.max(1, width)
        property real hoverOn: r.active ? 1 : 0
        property real expand: 0
        property real ab0: p.dur > 0 && p.b > 0 ? p.a / p.dur : 0
        property real ab1: p.dur > 0 && p.b > 0 ? p.b / p.dur : 0
        width: parent.width; anchors.bottom: parent.bottom; anchors.bottomMargin: r.active ? 3 : 10
        height: r.active ? 34 : 10
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
        fragmentShader: "../shaders/timeline.frag.qsb"
    }
    Repeater {
        model: p.chapters
        Rectangle { required property var modelData; visible: modelData.t > 1 && p.dur > 0; x: modelData.t / p.dur * r.width - 1; width: 2; y: bar.y; height: bar.height; color: "#99000000" }
    }
    Rectangle { visible: p.a >= 0 && p.dur > 0; x: p.a / Math.max(1, p.dur) * r.width - 1; width: 3; radius: 1; y: bar.y - 4; height: bar.height + 8; color: win.accent }
    Rectangle {
        id: head; x: r.shown * r.width - width / 2; width: 4; radius: 2; color: "white"
        y: bar.y - 5; height: bar.height + 10
    }
    // Preview
    Item {
        id: tip
        visible: opacity > 0; opacity: r.active && p.dur > 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 120 } }
        readonly property real t: r.scrubbing ? r.scrubT : r.hoverT
        readonly property string chapter: { let c = ""; for (const k of p.chapters) if (k.t <= t) c = k.title; return c }
        property int idx: Math.min(159, Math.floor(t / Math.max(.01, p.dur) * 160))
        property bool pic: !p.audioOnly && p.path.indexOf("://") < 0
        width: pic ? 232 : lab.width + 28; height: (pic ? th.height + 8 : 0) + 30
        x: Math.max(0, Math.min(r.width - width, (r.scrubbing ? r.shown * r.width : r.hoverX) - width / 2)); y: bar.y - height - 14
        Rectangle { visible: tip.pic; anchors.fill: th; anchors.margins: -2; radius: 13; color: "#50ffffff" }
        ShaderEffect {
            id: th; visible: tip.pic
            width: 232; height: width / Math.max(1.2, Math.min(2.6, p.vh ? p.vw / p.vh : 1.78))
            property var src: shot
            property size size: Qt.size(width, height)
            property size srcSize: shot.sourceSize.width ? shot.sourceSize : Qt.size(16, 9)
            property real radius: 11
            property real zoom: 1
            property real shade: 0
            fragmentShader: "../shaders/card.frag.qsb"
            Image { id: shot; visible: false; width: 1; height: 1; asynchronous: true; retainWhileLoading: true; cache: true; source: r.active && tip.pic ? app.picture(p.key, "t" + String(tip.idx).padStart(3, "0") + ".jpg") || app.picture(p.key, "t" + String(near(tip.idx)).padStart(3, "0") + ".jpg") : ""
                function near(i) { return Math.max(0, Math.min(159, Math.round((i - 16) / 32) * 32 + 16)) } }
        }
        Row {
            id: lab; spacing: 9; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
            Text { text: win.time(tip.t); color: "white"; font { family: "Glow Title"; pixelSize: 20; features: ({ "tnum": 1 }) } style: Text.Raised; styleColor: "#80000000" }
            Text { visible: text !== ""; text: tip.chapter; color: "#d8ffffff"; elide: Text.ElideRight; width: Math.min(implicitWidth, 170); font { family: "Glow Text"; pixelSize: 13 } anchors.baseline: parent.children[0].baseline }
        }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor; onPointChanged: r.hoverX = point.position.x }
    DragHandler {
        id: drag; target: null; dragThreshold: 0; yAxis.enabled: false
        onActiveChanged: if (!active && p.dur > 0) app.seek(r.scrubT, true)
        onCentroidChanged: if (active) { r.hoverX = centroid.position.x; r.scrubT = Math.max(0, Math.min(1, r.hoverX / r.width)) * p.dur; pace.restartIfIdle() }
    }
    // While dragging, jump between keyframes at a steady pace; land exactly on release.
    Timer { id: pace; interval: 70; property real last: -1; function restartIfIdle() { if (!running) start() } onTriggered: if (drag.active && Math.abs(last - r.scrubT) > .2) { last = r.scrubT; app.seek(r.scrubT, false) } }
    TapHandler { gesturePolicy: TapHandler.DragThreshold; onTapped: (e) => app.seek(Math.max(0, Math.min(1, e.position.x / r.width)) * p.dur, true) }
}
