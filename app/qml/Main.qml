import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import Afterglow

Window {
    id: win
    width: s.w; height: s.h; minimumWidth: 360; minimumHeight: 220
    color: "black"; title: p.open ? p.title + " - Afterglow" : "Afterglow"
    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowMinMaxButtonsHint | Qt.WindowSystemMenuHint
    visible: false
    property bool shown: false
    // Shown from the event loop, never from Python: the render thread needs the interpreter for the first frame.
    Timer { interval: 1; running: true; onTriggered: { win.shown = true; if (s.maximized) win.showMaximized(); else win.show(); win.requestActivate(); keysRoot.forceActiveFocus() } }
    onClosing: (e) => { e.accepted = false; bye() }
    function bye() { const z = maxed; hide(); app.quit(mini || full ? back.width : width, mini || full ? back.height : height, z || (full && wasMax)) }

    property color accent: p.open ? p.accent : "#ff9d5c"
    Behavior on accent { ColorAnimation { duration: 900 } }
    property alias glow: soft
    property bool full: false   // our own record: on Windows, Qt is not told (see glow.c)
    readonly property bool maxed: !full && (visibility === Window.Maximized || visibility === Window.FullScreen)   // Qt says FullScreen when there is no taskbar
    property bool wasMax: false
    property bool mini: false
    property rect back
    property bool speedOpen: false
    property bool linkOpen: false
    property bool keysOpen: false
    property var now: new Date()
    readonly property bool covered: linkOpen || keysOpen
    Timer { interval: 15000; running: true; repeat: true; onTriggered: win.now = new Date() }

    // ---- words and numbers
    function time(t) { t = Math.max(0, Math.floor(t + .01)); const h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60, s = String(t % 60).padStart(2, "0"); return h ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s }
    function left(t) { if (t < 60) return Math.max(1, Math.round(t)) + " s"; t = Math.round(t / 60); return t >= 60 ? Math.floor(t / 60) + " h " + t % 60 + " min" : Math.max(1, t) + " min" }
    function speedText(v) { return String(Math.round(v * 100) / 100) + "×" }
    function offset(v) { return Math.abs(v) < .005 ? "In sync" : Math.abs(v).toFixed(2).replace(/0$/, "") + " s " + (v > 0 ? "later" : "earlier") }

    // ---- actions
    function toggleFull() {
        if (mini) setMini(false)
        if (full) { full = false; if (!app.fullscreen(false)) { if (wasMax) showMaximized(); else showNormal() } }
        else { wasMax = maxed; back = wasMax ? Qt.rect(x, y, s.w, s.h) : Qt.rect(x, y, width, height); full = true; if (!app.fullscreen(true)) showFullScreen() }
        wake()
    }
    // The mini player starts from a normal window; Windows needs a moment to get back to one.
    Timer { id: toMini; interval: 80; onTriggered: win.setMini(true) }
    function toggleMax() { if (full) toggleFull(); else if (maxed) showNormal(); else showMaximized() }
    function setMini(on) {
        if (on === mini || (on && !p.open)) return
        toMini.stop()
        if (on && (full || maxed)) { if (full) toggleFull(); else showNormal(); toMini.start(); return }
        if (on) { back = Qt.rect(x, y, width, height); panel.tab = ""; mini = true
            const w = 440, h = Math.round(p.vw && p.vh ? Math.max(248, w * p.vh / p.vw) : 248), a = Screen; minimumHeight = 200
            width = w; height = h; x = a.virtualX + a.desktopAvailableWidth - w - 24; y = a.virtualY + a.desktopAvailableHeight - h - 24 }
        else { mini = false; x = back.x; y = back.y; width = back.width; height = back.height }
        app.topmost(on); wake()
    }
    function panelTo(t) { panel.tab = panel.tab === t ? "" : t; speedOpen = false }
    function nudge(by) { app.skip(by); bump.side(by); wake() }
    function vol(by) { app.volume(p.volume + by); bump.show(p.volume === 0 ? "speaker-x" : "speaker-high", Math.round(p.volume) + "%"); }
    function speed(by) { const v = Math.max(.25, Math.min(3, Math.round((p.speed + by) * 20) / 20)); app.setVideo("speed", v); bump.show("gauge", speedText(v)) }
    function subSize(by) { const v = Math.max(50, Math.min(250, Math.round(s.subScale + by))); app.setSetting("subScale", v); bump.show("subtitles", v + "%") }
    function pickFile() { files.open() } function pickSubs() { subFiles.open() } function pickFolder() { folder.open() }
    function wake() { chrome.shown = true; idle.restart() }
    function showTip(b, text, keys, below) { tipText.text = text; tipKey.text = keys; const c = b.mapToItem(null, b.width / 2, 0); tipBox.cx = c.x; tipBox.y = below ? c.y + b.height + 8 : c.y - 38; tipBox.owner = b; tipBox.on = true }
    function hideTip(b) { if (tipBox.owner === b) tipBox.on = false }

    FileDialog { id: files; title: "Open"; fileMode: FileDialog.OpenFiles; onAccepted: app.openUrls(selectedFiles)
        nameFilters: ["Video and music (*.mkv *.mp4 *.m4v *.mov *.avi *.webm *.wmv *.flv *.ts *.m2ts *.mts *.mpg *.mpeg *.vob *.ogv *.3gp *.mp3 *.flac *.wav *.m4a *.aac *.ogg *.opus *.wma *.mka)", "All files (*)"] }
    FileDialog { id: subFiles; title: "Add subtitles"; onAccepted: app.openUrls([selectedFile]); nameFilters: ["Subtitles (*.srt *.ass *.ssa *.vtt *.sub *.sup *.smi)", "All files (*)"] }
    FolderDialog { id: folder; title: "Add a folder to your library"; onAccepted: app.addFolder(selectedFolder) }

    Connections {
        target: app
        function onLeft() { panel.tab = ""; win.speedOpen = false; if (win.mini) win.setMini(false); chrome.shown = true }
        function onOpened() { win.wake(); keysRoot.forceActiveFocus() }
        function onEnded() { win.wake() }
        function onToast(icon, text) { if (icon === "resume") note.resume(parseFloat(text)); else note.say(icon, text) }
    }

    FocusScope {
        id: keysRoot; width: parent.width; height: win.full ? Math.min(parent.height, Screen.height) : parent.height; focus: true
        // In full screen on Windows the window is one row taller than the screen (see glow.c): lay out to the screen, not the window.
        Keys.onPressed: (e) => {
            const c = e.modifiers & Qt.ControlModifier; e.accepted = true
            if (win.covered) { if (e.key === Qt.Key_Escape || e.key === Qt.Key_Question) { win.linkOpen = win.keysOpen = false; keysRoot.forceActiveFocus() } else e.accepted = false; return }
            if (c && e.key === Qt.Key_O) return win.pickFile()
            if (c && e.key === Qt.Key_U) { win.linkOpen = true; return }
            if (c && e.key === Qt.Key_V) { link.paste(); return }
            if (c && (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal)) return win.subSize(5)
            if (c && e.key === Qt.Key_Minus) return win.subSize(-5)
            if (e.key === Qt.Key_Question || e.key === Qt.Key_F1) { win.keysOpen = true; return }
            if (e.key === Qt.Key_F || e.key === Qt.Key_F11) { if (!e.isAutoRepeat) win.toggleFull(); return }   // holding the key must not flip back and forth
            if (!p.open) { if (e.key === Qt.Key_Escape && win.full) win.toggleFull(); else e.accepted = false; return }
            switch (e.key) {
            case Qt.Key_Space: case Qt.Key_K: case Qt.Key_MediaPlay: case Qt.Key_MediaTogglePlayPause: case Qt.Key_MediaPause: bump.show(p.pause ? "play" : "pause", ""); app.toggle(); break
            case Qt.Key_Left: case Qt.Key_J: win.nudge(e.modifiers & Qt.ShiftModifier ? -60 : -10); break
            case Qt.Key_Right: case Qt.Key_L: win.nudge(e.modifiers & Qt.ShiftModifier ? 60 : 10); break
            case Qt.Key_Up: win.vol(5); break
            case Qt.Key_Down: win.vol(-5); break
            case Qt.Key_M: app.mute(!p.mute); bump.show(p.mute ? "speaker-x" : "speaker-high", ""); break
            case Qt.Key_BracketLeft: win.speed(-.05); break
            case Qt.Key_BracketRight: win.speed(.05); break
            case Qt.Key_Equal: app.setVideo("speed", 1); bump.show("gauge", "1×"); break
            case Qt.Key_Comma: app.step(-1); break
            case Qt.Key_Period: app.step(1); break
            case Qt.Key_N: case Qt.Key_PageDown: case Qt.Key_MediaNext: app.next(); break
            case Qt.Key_P: case Qt.Key_PageUp: case Qt.Key_MediaPrevious: app.prev(); break
            case Qt.Key_C: win.panelTo("subs"); break
            case Qt.Key_Q: win.panelTo("queue"); break
            case Qt.Key_V: win.panelTo("picture"); break
            case Qt.Key_A: win.panelTo("audio"); break
            case Qt.Key_S: app.shot(); break
            case Qt.Key_R: note.say("repeat", app.abLoop()); break
            case Qt.Key_I: win.setMini(!win.mini); break
            case Qt.Key_Backspace: if (win.mini) win.setMini(false); app.home(); break
            case Qt.Key_Escape: if (win.speedOpen) win.speedOpen = false; else if (panel.shown) panel.tab = ""; else if (win.mini) win.setMini(false); else if (win.full) win.toggleFull(); break
            default: if (e.key >= Qt.Key_0 && e.key <= Qt.Key_9 && !c) { app.seek(p.dur * (e.key - Qt.Key_0) / 10, true); win.wake() } else e.accepted = false
            }
        }

        // ---- picture ---------------------------------------------------------------------------
        Item {
            id: stage; anchors.fill: parent
            readonly property real ar: p.vw > 0 && p.vh > 0 ? p.vw / p.vh : 16 / 9
            readonly property bool cover: p.audioOnly
            Dusk { anchors.fill: parent; visible: p.open && stage.cover && p.cover === "" }
            // Two passes of blur on a postage stamp, stretched across the window
            ShaderEffectSource { id: stamp; width: 128; height: 72; visible: false; textureSize: Qt.size(128, 72); smooth: true; live: true
                sourceItem: p.open ? video : heroSmall; hideSource: false }
            ShaderEffect { id: pass1; width: 128; height: 72; visible: false; blending: false; property var src: stamp; property size dir: Qt.size(1.3 / 128, 0); fragmentShader: "../shaders/blur.frag.qsb"; layer.enabled: true; layer.smooth: true }
            ShaderEffect { id: pass2; width: 128; height: 72; visible: false; blending: false; property var src: pass1; property size dir: Qt.size(0, 1.3 / 72); fragmentShader: "../shaders/blur.frag.qsb"; layer.enabled: true; layer.smooth: true }
            ShaderEffectSource { id: soft; sourceItem: pass2; width: 128; height: 72; textureSize: Qt.size(128, 72); visible: false; smooth: true }
            Item { id: heroSmall; width: 128; height: 72; visible: false
                Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#1b1a3c" } GradientStop { position: .6; color: "#5a2752" } GradientStop { position: 1; color: "#24142c" } } }
                Image { anchors.fill: parent; source: p.history.length ? p.history[0].still : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false } }
            ShaderEffect {
                anchors.fill: parent; blending: false
                visible: !p.open || (s.ambient && !(stage.cover && p.cover === ""))
                property var src: soft; property real gain: p.open ? (stage.cover ? .55 : .62) : .20; property real sat: 1.35
                fragmentShader: "../shaders/ambient.frag.qsb"
            }
            VideoSurface {
                id: video; objectName: "video"
                readonly property real aw: stage.cover ? Math.min(stage.width * .5, stage.height * .46 * stage.ar) : stage.width
                readonly property real ah: stage.cover ? stage.height * .46 : stage.height
                readonly property bool fill: p.aspect === "fill"
                width: fill ? aw : Math.round(Math.min(aw, ah * stage.ar)); height: fill ? ah : Math.round(Math.min(ah, aw / stage.ar))
                x: Math.round((stage.width - width) / 2); y: Math.round((stage.height - height) / 2) - (stage.cover ? stage.height * .08 : 0)
                opacity: p.open && !(stage.cover && p.cover === "") ? 1 : .001
                mirrorVertically: false
            }
        }
        Shade { anchors.fill: parent; visible: p.open; shown: chrome.shown }
        // ---- pointer over the picture ----------------------------------------------------------
        Item {
            anchors.fill: parent; visible: p.open
            HoverHandler {
                id: over; cursorShape: chrome.shown ? Qt.ArrowCursor : Qt.BlankCursor
                property point lastP
                onPointChanged: { const q = point.position; if (Math.abs(q.x - lastP.x) + Math.abs(q.y - lastP.y) > 2) { lastP = q; win.wake() } }
                onHoveredChanged: if (!hovered && !p.pause) idle.restart()
            }
            // A MouseArea rather than handlers: it only sees what nothing above it has taken.
            MouseArea {
                id: pic; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: chrome.shown ? Qt.ArrowCursor : Qt.BlankCursor
                property point from; property bool moving: false; property real acc: 0
                onPressed: (e) => { from = Qt.point(e.x, e.y); moving = false; keysRoot.forceActiveFocus() }
                onPositionChanged: (e) => { if (!moving && !win.full && (pressedButtons & Qt.LeftButton) && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 10) { moving = true; win.startSystemMove() } }
                onClicked: (e) => { if (moving) return; if (e.button === Qt.RightButton) win.panelTo(panel.last); else once() }
                function once() { if (panel.shown || win.speedOpen) { panel.tab = ""; win.speedOpen = false } else single.restart() }
                onDoubleClicked: (e) => { if (e.button === Qt.LeftButton) twice() }
                function twice() { single.stop(); win.mini ? win.setMini(false) : win.toggleFull() }
                onWheel: (e) => { if (e.modifiers & Qt.ControlModifier) return win.subSize(e.angleDelta.y / 24); acc += e.angleDelta.y; while (Math.abs(acc) >= 60) { win.vol(acc > 0 ? 2.5 : -2.5); acc -= acc > 0 ? 60 : -60 } }
                Timer { id: single; interval: 210; onTriggered: { bump.show(p.pause ? "play" : "pause", ""); app.toggle() } }
            }
            Caption { id: caption; anchors.fill: parent; visible: !stage.cover; controls: chrome.shown; tiny: chrome.tiny; sample: panel.tab === "subs" && p.sid !== 0; onTapped: pic.once(); onDoubleTapped: pic.twice(); onRightTapped: win.panelTo("subs") }
        }
        Timer { id: idle; interval: 2300; onTriggered: if (p.open && !p.pause && !chrome.hovering && !panel.shown && !win.speedOpen && !chrome.busyUi && !win.covered && !caption.held) { chrome.shown = false; tipBox.on = false } else restart() }

        PlayerView { id: chrome; anchors.fill: parent; visible: p.open; enabled: p.open }
        Text { visible: p.open && stage.cover; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * (p.cover ? .70 : .3); width: parent.width - 100; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: p.title; color: "white"; font { family: "Glow Title"; pixelSize: 46 } opacity: chrome.shown ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 300 } } }

        // Loading: a line of light, not a spinner
        Rectangle { id: busy; visible: p.open && p.busy && late.done; height: 3; radius: 2; color: win.accent; y: parent.height / 2; width: 160; x: (parent.width - width) / 2
            SequentialAnimation on opacity { running: busy.visible; loops: Animation.Infinite; NumberAnimation { from: .25; to: 1; duration: 600; easing.type: Easing.InOutSine } NumberAnimation { from: 1; to: .25; duration: 600; easing.type: Easing.InOutSine } }
            Timer { id: late; property bool done: false; interval: 450; running: p.busy; onTriggered: done = true; onRunningChanged: if (!p.busy) done = false } }

        HomeView { id: home; anchors.fill: parent; opacity: p.open ? 0 : 1; visible: opacity > 0; enabled: !p.open; Behavior on opacity { NumberAnimation { duration: 260 } } scale: 1 + (1 - opacity) * .025 }

        SidePanel { id: panel; y: 70; height: parent.height - 70 - (win.width < 1100 ? 20 : 20); onShownChanged: { win.wake(); if (!shown) keysRoot.forceActiveFocus() } }

        // ---- window bar ------------------------------------------------------------------------
        Item {
            id: bar; width: parent.width; height: 48; z: 5
            readonly property bool on: !p.open || chrome.shown || panel.shown
            Item { width: parent.width - 150; height: 14 // the very top edge always moves the window
                DragHandler { target: null; enabled: !win.full; onActiveChanged: if (active) win.startSystemMove() } }
            Item { x: 300; width: parent.width - 640; height: 48; visible: !p.open
                DragHandler { target: null; enabled: !win.full; onActiveChanged: if (active) win.startSystemMove() }
                TapHandler { onDoubleTapped: win.toggleMax() } }
            MouseArea { anchors.fill: caps; enabled: caps.visible }
            Row {
                id: caps; anchors.right: parent.right; opacity: bar.on ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 200 } }
                Repeater {
                    model: ["minus", "square", "x"]   // fixed: a button must outlive its own click
                    Rectangle {
                        required property string modelData
                        readonly property string icon: modelData === "square" && (win.maxed || win.full) ? "cards" : modelData
                        visible: !win.mini || modelData === "x"
                        width: 46; height: 40; color: wh.hovered ? (modelData === "x" ? "#e0333f" : "#2effffff") : "transparent"
                        Accessible.role: Accessible.Button; Accessible.name: ({ minus: "Minimise", square: "Maximise", cards: "Restore", x: "Close" })[icon]
                        Icon { anchors.centerIn: parent; name: parent.icon; px: 14 }
                        HoverHandler { id: wh }
                        TapHandler { onTapped: { if (modelData === "minus") win.showMinimized(); else if (modelData === "x") win.bye(); else win.toggleMax() } }
                    }
                }
            }
        }

        // ---- feedback --------------------------------------------------------------------------
        Item {
            id: bump; anchors.centerIn: parent; opacity: 0; property real sx: 0; property string say: ""
            function show(i, t) { sx = 0; bi.name = i; say = t; pop.restart() }
            function side(by) { const same = pop.running && sx !== 0 && (sx > 0) === (by > 0); total = same ? total + by : by; sx = by > 0 ? 1 : -1; bi.name = by > 0 ? "arrow-clockwise" : "arrow-counter-clockwise"; say = Math.abs(total) + " s"; pop.restart() }
            property real total: 0
            Glass { id: bg; width: bump.say ? bl.width + 78 : 84; height: bump.say ? 60 : 84; radius: height / 2; x: bump.sx * win.width * .28 - width / 2; y: -height / 2; rx: win.width / 2 + x; ry: win.height / 2 + y; dim: .35 }
            Row { spacing: 12; x: bg.x + (bg.width - width) / 2; y: -height / 2; Icon { id: bi; px: bump.say ? 24 : 34; anchors.verticalCenter: parent.verticalCenter }
                Text { id: bl; visible: text !== ""; text: bump.say; color: "white"; anchors.verticalCenter: parent.verticalCenter; font { family: "Glow Title"; pixelSize: 28; features: ({ "tnum": 1 }) } } }
            SequentialAnimation { id: pop; NumberAnimation { target: bump; property: "opacity"; to: 1; duration: 80 } PauseAnimation { duration: 420 } NumberAnimation { target: bump; property: "opacity"; to: 0; duration: 260 } }
        }
        Item {
            id: note; property string icon: ""; property real t0: 0; property bool on: false
            function say(i, t) { icon = i; t0 = 0; nt.text = t; on = true; gone.interval = 2800; gone.restart() }
            function resume(t) { icon = "arrow-counter-clockwise"; t0 = t; nt.text = "Continuing from " + win.time(t); on = true; gone.interval = 6000; gone.restart() }
            width: nr.width + 40; height: 46; x: (parent.width - width) / 2; y: on ? 84 : 66; opacity: on ? 1 : 0; visible: opacity > 0
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: 180 } }
            Glass { anchors.fill: parent; radius: 23; rx: note.x; ry: note.y; dim: .4 }
            MouseArea { anchors.fill: parent }
            Row { id: nr; anchors.centerIn: parent; spacing: 12
                Icon { name: note.icon; px: 18; anchors.verticalCenter: parent.verticalCenter }
                Text { id: nt; color: "white"; font { family: "Glow Text"; pixelSize: 15 } anchors.verticalCenter: parent.verticalCenter }
                Text { visible: note.t0 > 0; text: "Start over"; color: win.accent; font { family: "Glow Text Strong"; pixelSize: 15 } anchors.verticalCenter: parent.verticalCenter; Hover {} TapHandler { onTapped: { app.seek(0, true); note.on = false } } } }
            Timer { id: gone; onTriggered: note.on = false }
        }
        Item {
            id: tipBox; property bool on: false; property real cx: 0; property var owner: null; z: 20
            width: tr.width + 24; height: 32; x: Math.max(8, Math.min(win.width - width - 8, cx - width / 2)); opacity: on ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 110 } }
            Rectangle { anchors.fill: parent; radius: 9; color: "#f0181420" }
            Row { id: tr; anchors.centerIn: parent; spacing: 9; Text { id: tipText; color: "white"; font { family: "Glow Text"; pixelSize: 13 } } Text { id: tipKey; visible: text !== ""; color: "#98ffffff"; font { family: "Glow Text"; pixelSize: 13 } } }
        }

        // ---- drop ------------------------------------------------------------------------------
        DropArea { id: drop; anchors.fill: parent; onDropped: (e) => { if (e.hasUrls) { app.openUrls(e.urls); e.accept() } } }
        Rectangle { anchors.fill: parent; z: 30; color: "#8c000000"; opacity: drop.containsDrag ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 140 } }
            Rectangle { anchors { fill: parent; margins: 18 } radius: 22; color: "transparent"; border { width: 3; color: win.accent } }
            Text { anchors.centerIn: parent; text: "Let go to play"; color: "white"; font { family: "Glow Title"; pixelSize: 56 } } }

        // ---- dialogs ---------------------------------------------------------------------------
        Item {
            anchors.fill: parent; z: 25; opacity: win.covered ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 150 } }
            Rectangle { anchors.fill: parent; color: "#99000000" }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: (w) => w.accepted = true; onClicked: { win.linkOpen = win.keysOpen = false; keysRoot.forceActiveFocus() } }
            Item {
                id: link; visible: win.linkOpen; width: Math.min(560, parent.width - 40); height: 186; anchors.centerIn: parent
                function go() { const u = lt.text.trim(); if (u.indexOf("://") > 0) { win.linkOpen = false; app.openPath(u); keysRoot.forceActiveFocus() } }
                function paste() { win.linkOpen = true; lt.selectAll(); lt.paste() }
                onVisibleChanged: if (visible) { lt.forceActiveFocus(); lt.selectAll() }
                Glass { anchors.fill: parent; radius: 22; rx: link.x; ry: link.y }
                MouseArea { anchors.fill: parent }
                Text { x: 26; y: 20; text: "Open a link"; color: "white"; font { family: "Glow Title"; pixelSize: 30 } }
                Rectangle { x: 26; y: 70; width: parent.width - 52; height: 44; radius: 12; color: "#30000000"; border { width: lt.activeFocus ? 2 : 1; color: lt.activeFocus ? win.accent : "#40ffffff" }
                    TextInput { id: lt; anchors { fill: parent; leftMargin: 14; rightMargin: 14 } clip: true; verticalAlignment: TextInput.AlignVCenter; color: "white"; selectionColor: win.accent; selectByMouse: true; font { family: "Glow Text"; pixelSize: 15 } onAccepted: link.go() }
                    Text { visible: lt.text === ""; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Direct link to a video, or a live stream (.m3u8)"; color: "#90ffffff"; font: lt.font } }
                PillButton { anchors { right: parent.right; bottom: parent.bottom; margins: 22 } height: 40; primary: true; text: "Play"; opacity: lt.text.indexOf("://") > 0 ? 1 : .4; onClicked: link.go() }
            }
            Item {
                id: keys; visible: win.keysOpen; width: Math.min(740, parent.width - 40); height: Math.min(506, parent.height - 40); anchors.centerIn: parent
                Glass { anchors.fill: parent; radius: 22; rx: keys.x; ry: keys.y }
                MouseArea { anchors.fill: parent }
                Text { x: 30; y: 22; text: "Keyboard shortcuts"; color: "white"; font { family: "Glow Title"; pixelSize: 32 } }
                Grid {
                    x: 30; y: 80; columns: 2; columnSpacing: 40; rowSpacing: 3; readonly property real cw: (keys.width - 100) / 2
                    Repeater {
                        model: [["Play or pause", "Space"], ["Full screen", "F"], ["Back or forward 10 s", "←  →"], ["Mini player", "I"], ["Back or forward 1 min", "Shift ←  →"], ["Up next", "Q"], ["Volume", "↑  ↓"], ["Subtitles", "C"], ["Mute", "M"], ["Sound", "A"], ["Slower or faster", "[  ]"], ["Picture", "V"], ["Normal speed", "="], ["Save this frame", "S"], ["One frame back or on", ",  ."], ["Loop a part", "R"], ["Jump to 0 to 90%", "0 to 9"], ["Next or previous file", "N  P"], ["Open files", "Ctrl O"], ["Back to library", "Backspace"], ["Bigger or smaller subtitles", "Ctrl +  -"]]
                        Item { required property var modelData; width: parent.cw; height: 33
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: "#e0ffffff"; font { family: "Glow Text"; pixelSize: 15 } }
                            Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: kt.width + 18; height: 25; radius: 7; color: "#28ffffff"; Text { id: kt; anchors.centerIn: parent; text: modelData[1]; color: "white"; font { family: "Glow Text Strong"; pixelSize: 13 } } } }
                    }
                }
            }
        }
    }
}
