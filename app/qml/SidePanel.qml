import QtQuick
Item {
    id: r
    property string tab: ""
    readonly property bool shown: tab !== ""
    property string last: "queue"
    onTabChanged: if (tab) last = tab
    width: Math.min(372, win.width - 40)
    x: win.width - (shown ? width + 20 : -10)
    visible: x < win.width
    Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
    Glass { anchors.fill: parent; rx: r.x; ry: r.y; radius: 22; dim: .40 }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = true; hoverEnabled: true }
    Row {
        id: tabs; x: 14; y: 14; spacing: 4
        Repeater {
            model: [{ i: "queue", n: "queue", t: "Up next" }, { i: "subtitles", n: "subs", t: "Subtitles" }, { i: "waveform", n: "audio", t: "Sound" }, { i: "sliders-horizontal", n: "picture", t: "Picture" }]
            IconButton { required property var modelData; icon: modelData.i; on: r.last === modelData.n; tip: modelData.t; tipBelow: true; onClicked: r.tab = modelData.n }
        }
    }
    IconButton { anchors { right: parent.right; top: parent.top; margins: 14 } icon: "x"; px: 17; tip: "Close"; tipBelow: true; onClicked: r.tab = "" }
    Text { id: head; x: 24; y: 72; text: ({ queue: "Up next", subs: "Subtitles", audio: "Sound", picture: "Picture" })[r.last]; color: "white"; font { family: "Glow Title"; pixelSize: 32 } }
    Loader {
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; leftMargin: 24; rightMargin: 24; topMargin: 14; bottomMargin: 16 }
        sourceComponent: r.visible ? ({ queue: queue, subs: subs, audio: audio, picture: picture })[r.last] : null
    }

    component Track: Rectangle {
        property string label
        property string note
        property bool sel
        signal picked()
        width: parent ? parent.width : 300; height: 42; radius: 10; color: th.hovered ? "#1effffff" : "transparent"
        activeFocusOnTab: true; border.width: activeFocus ? 2 : 0; border.color: "white"; Keys.onReturnPressed: picked()
        Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "check"; px: 16; opacity: parent.sel ? 1 : 0 }
        Text { id: tl; x: 34; anchors.verticalCenter: parent.verticalCenter; text: parent.label; color: "white"; elide: Text.ElideRight; width: Math.min(implicitWidth, parent.width - 50); font { family: parent.sel ? "Glow Text Strong" : "Glow Text"; pixelSize: 15 } }
        Text { anchors { left: tl.right; leftMargin: 10; right: parent.right; rightMargin: 10; baseline: tl.baseline } text: parent.note; color: "#a0ffffff"; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; font { family: "Glow Text"; pixelSize: 13 } }
        Hover { id: th }
        TapHandler { onTapped: parent.picked() }
    }
    component Scroll: Flickable { id: fl; contentHeight: children[0].children[0] ? children[0].children[0].height : 0; clip: true; boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { view: fl } }
    component Gap: Item { width: 1; height: 10 }

    Component {
        id: queue
        ListView {
            id: ql; clip: true; model: p.playlist; spacing: 2; boundsBehavior: Flickable.StopAtBounds
            Component.onCompleted: positionViewAtIndex(p.index, ListView.Center)
            SmoothWheel { view: ql }
            header: Column {
                width: ql.width; bottomPadding: 12
                Toggle { label: "Play the next one automatically"; on: s.autoplay; onFlipped: (v) => app.setSetting("autoplay", v) }
                Choice { width: parent.width; value: s.loop; options: [{ v: "off", t: "No repeat" }, { v: "one", t: "Repeat one" }, { v: "all", t: "Repeat all" }]; onPicked: (v) => app.setSetting("loop", v) }
            }
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool now: index === p.index
                width: ql.width; height: 50; radius: 10; color: now ? "#26ffffff" : qh.hovered ? "#16ffffff" : "transparent"
                Rectangle { visible: parent.now; x: 0; width: 3; height: 22; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: win.accent }
                Column {
                    anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; text: modelData.title; elide: Text.ElideRight; color: "white"; font { family: now ? "Glow Text Strong" : "Glow Text"; pixelSize: 15 } }
                    Text { visible: text !== ""; width: parent.width; text: modelData.detail; elide: Text.ElideRight; color: "#a0ffffff"; font { family: "Glow Text"; pixelSize: 13 } }
                }
                Hover { id: qh }
                TapHandler { onTapped: app.play(index) }
            }
        }
    }
    Component {
        id: subs
        Scroll {
            Column {
                width: parent.width; spacing: 4
                Track { label: "Off"; sel: p.sid === 0; onPicked: app.track("sid", 0) }
                Repeater { model: p.subs; Track { required property var modelData; label: modelData.label; note: modelData.note; sel: p.sid === modelData.id; onPicked: app.track("sid", modelData.id) } }
                Track { label: "Add a subtitle file"; onPicked: win.pickSubs() }
                Gap {}
                Labelled { label: "Size"; reading: Math.round(s.subScale) + "%" }
                Slide { width: parent.width; from: 50; to: 250; stepBy: 1; mark: 100; value: s.subScale; onMoved: (v) => app.setSetting("subScale", v) }
                Labelled { label: "Up and down"; reading: s.subY >= 100 ? "Bottom" : Math.round(100 - s.subY) + "% up" }
                Slide { width: parent.width; from: 0; to: 100; stepBy: 1; value: s.subY; onMoved: (v) => app.setSetting("subY", v) }
                Labelled { visible: p.subHere || p.sid === 0; label: "Left and right"; reading: Math.round(s.subX) === 50 ? "Centre" : Math.round(Math.abs(s.subX - 50) * 2) + (s.subX < 50 ? "% left" : "% right") }
                Slide { visible: p.subHere || p.sid === 0; width: parent.width; from: 0; to: 100; stepBy: 1; mark: 50; value: s.subX; onMoved: (v) => app.setSetting("subX", v) }
                Text { width: parent.width; wrapMode: Text.Wrap; color: "#a0ffffff"; font { family: "Glow Text"; pixelSize: 13 } bottomPadding: 4
                    text: p.sid === 0 || p.subHere ? "You can also drag the subtitles on the picture, and pull their corner to resize." : "This track has its own design, so it only moves up and down." }
                Track { visible: s.subScale !== 100 || s.subX !== 50 || s.subY !== 100; label: "Back to normal size and place"; onPicked: { app.setSetting("subScale", 100); app.setSetting("subX", 50); app.setSetting("subY", 100) } }
                Labelled { label: "Timing"; reading: win.offset(p.subDelay) }
                Slide { width: parent.width; from: -5; to: 5; stepBy: .1; mark: 0; value: p.subDelay; onMoved: (v) => app.setVideo("subDelay", v) }
            }
        }
    }
    Component {
        id: audio
        Scroll {
            Column {
                width: parent.width; spacing: 4
                Repeater { model: p.audios; Track { required property var modelData; label: modelData.label; note: modelData.note; sel: p.aid === modelData.id; onPicked: app.track("aid", modelData.id) } }
                Gap {}
                Labelled { label: "Volume"; reading: Math.round(p.volume) + "%" }
                Slide { width: parent.width; from: 0; to: 150; stepBy: 1; mark: 100; value: p.volume; onMoved: (v) => app.volume(v) }
                Toggle { label: "Night mode"; note: "Quiet scenes louder, loud scenes softer"; on: s.night; onFlipped: (v) => app.setSetting("night", v) }
                Toggle { label: "Clearer voices"; note: "Lifts speech above music and effects"; on: s.voice; onFlipped: (v) => app.setSetting("voice", v) }
                Gap {}
                Labelled { label: "Timing"; reading: win.offset(p.audioDelay) }
                Slide { width: parent.width; from: -2; to: 2; stepBy: .05; mark: 0; value: p.audioDelay; onMoved: (v) => app.setVideo("audioDelay", v) }
            }
        }
    }
    Component {
        id: picture
        Scroll {
            Column {
                width: parent.width; spacing: 4
                Choice { width: parent.width; value: p.look; options: [{ v: "natural", t: "Natural" }, { v: "vivid", t: "Vivid" }, { v: "cinema", t: "Cinema" }, { v: "bright", t: "Bright" }]; onPicked: (v) => app.look(v) }
                Gap {}
                Repeater {
                    model: [["brightness", "Brightness"], ["contrast", "Contrast"], ["saturation", "Colour"], ["gamma", "Shadows"]]
                    Column { required property var modelData; width: parent.width
                        Labelled { label: modelData[1]; reading: (p[modelData[0]] > 0 ? "+" : "") + p[modelData[0]] }
                        Slide { width: parent.width; from: -50; to: 50; stepBy: 1; mark: 0; value: p[modelData[0]]; onMoved: (v) => app.setVideo(modelData[0], v) } }
                }
                Labelled { label: "Zoom"; reading: Math.round(Math.pow(2, p.zoom) * 100) + "%" }
                Slide { width: parent.width; from: -.5; to: 1; stepBy: .02; mark: 0; value: p.zoom; onMoved: (v) => app.setVideo("zoom", v) }
                Labelled { label: "Shape" }
                Choice { width: parent.width; value: p.aspect; options: [{ v: "auto", t: "Original" }, { v: "fill", t: "Fill" }, { v: "16:9", t: "16:9" }, { v: "4:3", t: "4:3" }, { v: "2.35:1", t: "2.35" }]; onPicked: (v) => app.setVideo("aspect", v) }
                Gap {}
                Toggle { label: "Ambient light"; note: "Fills the space around the picture with its own glow"; on: s.ambient; onFlipped: (v) => app.setSetting("ambient", v) }
                Toggle { label: "Best picture quality"; note: "Sharper scaling. Turn off to save battery"; on: s.quality; onFlipped: (v) => app.setSetting("quality", v) }
            }
        }
    }
}
