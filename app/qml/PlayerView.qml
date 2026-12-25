import QtQuick
Item {
    id: r
    property bool shown: true
    property alias busyUi: line.scrubbing
    readonly property bool hovering: dock.hovered || line.active
    readonly property real m: win.width < 760 ? 20 : 32
    readonly property bool small: win.width < 760
    readonly property bool tiny: win.mini || win.width < 520 || win.height < 320

    MouseArea { x: 0; y: 0; width: top.x + 56; height: 64; enabled: top.visible }
    Row {
        id: top; x: r.m - 10; y: (r.shown ? 0 : -14) + 14; spacing: 8; opacity: r.shown && !r.tiny ? 1 : 0; visible: opacity > 0
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: 200 } }
        IconButton { icon: "arrow-u-up-left"; tip: "Back to library"; keys: "Backspace"; tipBelow: true; onClicked: app.home() }
        Column {
            y: 3
            Text { text: p.title; color: "white"; elide: Text.ElideRight; width: Math.min(implicitWidth, win.width - 300); font { family: "Glow Title"; pixelSize: 30 } }
            Text { visible: text !== ""; text: p.detail && p.info ? p.detail + ",  " + p.info : p.detail || p.info; color: "#c0ffffff"; font { family: "Glow Text"; pixelSize: 14 } }
        }
    }

    Item {
        id: dockbox
        x: r.m; width: parent.width - r.m * 2; height: r.tiny ? 74 : 162
        y: parent.height - height - (r.tiny ? 8 : 14) + (r.shown ? 0 : 22)
        opacity: r.shown ? 1 : 0; visible: opacity > 0
        Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: 200 } }
        MouseArea { anchors { fill: parent; topMargin: r.tiny ? 0 : 46 } HoverHandler { id: dock } }   // presses here belong to the controls, never to the picture behind; the strip above is shared with the subtitles

        Row {
            id: clock; visible: !r.tiny; y: 0; spacing: 14; opacity: line.active ? .0 : 1; Behavior on opacity { NumberAnimation { duration: 140 } }
            Text { id: big; text: win.time(p.pos); color: "white"; font { family: "Glow Title"; pixelSize: 44; features: ({ "tnum": 1 }) } }
            Text { anchors.baseline: big.baseline; color: "#ccffffff"; font { family: "Glow Text"; pixelSize: 15 }
                text: { let c = ""; for (const k of p.chapters) if (k.t <= p.pos + .05) c = k.title; return c } }
        }
        Column {
            visible: !r.tiny; anchors { right: parent.right } y: 10; spacing: 0; opacity: line.active ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 140 } }
            Text { anchors.right: parent.right; text: "−" + win.time(Math.max(0, p.dur - p.pos)); color: "white"; font { family: "Glow Title"; pixelSize: 22; features: ({ "tnum": 1 }) } }
            Text { anchors.right: parent.right; visible: p.dur > 600; color: "#b0ffffff"; font { family: "Glow Text"; pixelSize: 13 }
                text: "Ends at " + Qt.formatTime(new Date(win.now.getTime() + (p.dur - p.pos) / p.speed * 1000), Qt.locale().timeFormat(Locale.ShortFormat)) }
        }
        Timeline { id: line; width: parent.width; y: r.tiny ? -14 : 56 }

        Row {
            id: leftSide; anchors { left: parent.left; leftMargin: -8; bottom: parent.bottom } spacing: 2; visible: !r.tiny
            IconButton { icon: p.mute || p.volume === 0 ? "speaker-x" : p.volume < 50 ? "speaker-low" : "speaker-high"; tip: p.mute ? "Unmute" : "Mute"; keys: "M"; anchors.verticalCenter: parent.verticalCenter; onClicked: app.mute(!p.mute) }
            Slide { width: r.small ? 84 : 116; anchors.verticalCenter: parent.verticalCenter; from: 0; to: 150; mark: NaN; value: p.mute ? 0 : p.volume; fill: p.volume > 100 ? win.accent : "white"; onMoved: (v) => app.volume(v) }
            Rectangle {
                width: 54; height: 34; radius: 17; anchors.verticalCenter: parent.verticalCenter; color: sh.hovered || win.speedOpen ? "#24ffffff" : "transparent"; visible: !r.small
                Text { anchors.centerIn: parent; text: win.speedText(p.speed); color: p.speed === 1 ? "white" : win.accent; font { family: "Glow Title"; pixelSize: 19; features: ({ "tnum": 1 }) } }
                Hover { id: sh } TapHandler { onTapped: win.speedOpen = !win.speedOpen }
            }
        }
        Row {
            id: mid; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } spacing: r.tiny || r.small ? 0 : 6; height: 52
            anchors.horizontalCenterOffset: r.small && !r.tiny ? 6 : 0
            IconButton { visible: !r.small; anchors.verticalCenter: parent.verticalCenter; icon: "skip-back"; tip: "Previous"; keys: "P"; onClicked: app.prev() }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "arrow-counter-clockwise"; tip: "Back 10 seconds"; keys: "←"; onClicked: win.nudge(-10) }
            Rectangle {
                width: 56; height: 56; radius: 28; anchors.verticalCenter: parent.verticalCenter; color: "white"; scale: pt.pressed ? .93 : ph.hovered ? 1.06 : 1
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Accessible.role: Accessible.Button; Accessible.name: p.pause ? "Play" : "Pause"
                activeFocusOnTab: true; border.width: activeFocus ? 3 : 0; border.color: win.accent; Keys.onReturnPressed: app.toggle()
                Icon { anchors.centerIn: parent; anchors.horizontalCenterOffset: p.pause ? 1.5 : 0; name: p.pause ? "play" : "pause"; px: 24; layer.enabled: true; layer.effect: Tint { tint: "#120d16" } }
                Hover { id: ph } TapHandler { id: pt; onTapped: app.toggle() }
            }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "arrow-clockwise"; tip: "Forward 10 seconds"; keys: "→"; onClicked: win.nudge(10) }
            IconButton { visible: !r.small; anchors.verticalCenter: parent.verticalCenter; icon: "skip-forward"; tip: "Next"; keys: "N"; enabled2: p.index + 1 < p.playlist.length || s.loop === "all"; onClicked: app.next() }
        }
        Row {
            anchors { right: parent.right; rightMargin: -8; bottom: parent.bottom } spacing: 2; height: 52; visible: !r.tiny
            IconButton { anchors.verticalCenter: parent.verticalCenter; visible: !p.audioOnly; icon: "subtitles"; on: panel.tab === "subs"; tip: "Subtitles"; keys: "C"; onClicked: win.panelTo("subs") }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "waveform"; on: panel.tab === "audio"; tip: "Sound"; onClicked: win.panelTo("audio"); visible: !r.small }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "sliders-horizontal"; on: panel.tab === "picture"; tip: "Picture"; onClicked: win.panelTo("picture"); visible: !r.small && !p.audioOnly }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "queue"; on: panel.tab === "queue"; tip: "Up next"; keys: "Q"; onClicked: win.panelTo("queue") }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: "picture-in-picture"; tip: "Mini player"; keys: "I"; onClicked: win.setMini(true); visible: !r.small }
            IconButton { anchors.verticalCenter: parent.verticalCenter; icon: win.full ? "corners-in" : "corners-out"; tip: win.full ? "Leave full screen" : "Full screen"; keys: "F"; onClicked: win.toggleFull() }
        }
        IconButton { visible: r.tiny && win.mini; anchors { right: parent.right; rightMargin: -8; bottom: parent.bottom; bottomMargin: 5 } icon: "corners-out"; tip: ""; onClicked: win.setMini(false) }
    }

    // Speed: a small dial above its button
    Item {
        id: sp; visible: opacity > 0; opacity: win.speedOpen && r.shown ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
        x: r.m; y: dockbox.y + 62 - height + 24; width: 330; height: 104
        Glass { anchors.fill: parent; rx: sp.x; ry: sp.y; radius: 18 }
        MouseArea { anchors.fill: parent; hoverEnabled: true }
        Column { x: 16; y: 14; width: parent.width - 32; spacing: 12
            Slide { width: parent.width; from: .25; to: 3; stepBy: .05; mark: 1; value: p.speed; onMoved: (v) => app.setVideo("speed", Math.round(v * 100) / 100) }
            Choice { width: parent.width; value: p.speed; options: [{ v: .5, t: "0.5×" }, { v: 1, t: "1×" }, { v: 1.25, t: "1.25×" }, { v: 1.5, t: "1.5×" }, { v: 2, t: "2×" }]; onPicked: (v) => app.setVideo("speed", v) }
        }
    }
}
