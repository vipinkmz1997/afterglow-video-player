import QtQuick
// The subtitle line. Drag it anywhere, pull its corner to resize. It rests at the bottom centre and steps up only when the controls need the room.
Item {
    id: r
    property string text: p.subText
    property string outline: p.subOutline
    property bool above: p.subTop
    property bool sample: false          // show an example when no line is on screen, so changes can be seen
    property bool controls: false        // the dock is showing
    property bool tiny: false
    readonly property bool live: text !== ""
    readonly property bool held: grab.moving || pull.pressed
    readonly property bool lit: held || ((area.hovered || pull.containsMouse) && controls && !tiny)
    readonly property bool centred: grab.moving && s.subX === 50
    signal tapped()
    signal doubleTapped()
    signal rightTapped()

    readonly property real edge: height * .055
    property real cx: s.subX / 100; Behavior on cx { enabled: !r.held; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    property real down: s.subY / 100; Behavior on down { enabled: !r.held; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    property real size: s.subScale / 100; Behavior on size { enabled: !r.held; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    // Just above the timeline; lines wide enough to meet the clock at either end go above that too.
    property real room: !controls || held ? 0 : tiny ? 84 : box.width > width - 560 ? 178 : 116
    Behavior on room { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    readonly property real base: Math.max(13, .042 * Math.min(height, width * 9 / 16))

    readonly property real bottomLine: Math.min(edge + (height - 2 * edge) * down, height - room)
    // For tracks the player draws: the same place, as mpv's percentage of the picture height
    readonly property real playerPos: Math.max(0, Math.min(100, down * 100, 100 * (1 - (room - (height - video.y - video.height) - edge * .6) / Math.max(1, video.height))))
    onPlayerPosChanged: app.playerSubs(size, playerPos)
    onSizeChanged: app.playerSubs(size, playerPos)

    Item {
        id: box
        visible: (r.live || r.held || r.sample) && p.subHere
        readonly property string words: r.live ? r.text : "Subtitles look like this"
        readonly property string under: r.live ? r.outline : words
        width: front.contentWidth + 28; height: front.contentHeight + 10
        x: Math.max(8, Math.min(r.width - width - 8, r.width * r.cx - width / 2))
        y: r.above && r.live && !r.held && s.subY === 100 ? r.edge : Math.max(8, Math.min(r.height - height - 4, r.bottomLine - height + 5))

        Rectangle { anchors.fill: parent; radius: 12; color: "#38000000"; border { width: 1; color: "#a0ffffff" } opacity: r.lit ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
        component Line: Text {
            width: r.width * .84; anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.StyledText; lineHeight: 1.02
            font { family: Qt.platform.os === "windows" ? "Segoe UI" : "Glow Text Strong"; weight: Qt.platform.os === "windows" ? Font.DemiBold : Font.Normal; pixelSize: Math.round(r.base * r.size * 4) / 4 }
        }
        Item {   // outline: the line itself in black, set around a small circle, then once more below as a shadow
            anchors.fill: parent; opacity: .82; layer.enabled: true
            readonly property real w: Math.max(1, front.font.pixelSize * .052)
            Repeater { model: 12; Line { required property int index; text: box.under; color: "black"; anchors.horizontalCenterOffset: parent.w * Math.cos(index * Math.PI / 6); anchors.verticalCenterOffset: parent.w * Math.sin(index * Math.PI / 6) } }
            Line { text: box.under; color: "black"; anchors.verticalCenterOffset: parent.w * 2 }
        }
        Line { id: front; text: box.words; color: "white" }

        HoverHandler { id: area }
        MouseArea {
            id: grab; anchors.fill: parent; enabled: !r.tiny; acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: moving ? Qt.ClosedHandCursor : r.controls ? Qt.OpenHandCursor : Qt.BlankCursor
            property bool moving: false; property point from; property real mx; property real my
            onPressed: (e) => { from = mapToItem(r, e.x, e.y); mx = box.x + box.width / 2; my = box.y + box.height - 5 }
            onPositionChanged: (e) => {
                const q = mapToItem(r, e.x, e.y), dx = q.x - from.x, dy = q.y - from.y
                if (!moving && Math.abs(dx) + Math.abs(dy) < 8) return
                moving = true
                let x = (mx + dx) / r.width * 100, y = (my + dy - r.edge) / (r.height - 2 * r.edge) * 100
                if (Math.abs(x - 50) / 100 * r.width < 12) x = 50
                if (y > 100 - 1200 / r.height) y = 100
                app.setSetting("subX", Math.max(0, Math.min(100, x))); app.setSetting("subY", Math.max(0, Math.min(100, y)))
            }
            onReleased: (e) => { if (moving) stop.restart(); else if (e.button === Qt.RightButton) r.rightTapped() }
            onCanceled: moving = false
            onClicked: (e) => { if (!moving && e.button === Qt.LeftButton) r.tapped() }
            onDoubleClicked: (e) => { if (e.button === Qt.LeftButton) r.doubleTapped() }
            Timer { id: stop; interval: 1; onTriggered: grab.moving = false }
        }
        Rectangle {
            width: 16; height: 16; radius: 8; color: win.accent; border { width: 2; color: "white" } x: parent.width - 9; y: -7
            opacity: r.lit ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
            MouseArea {
                id: pull; anchors { fill: parent; margins: -9 } enabled: !r.tiny; hoverEnabled: enabled; cursorShape: Qt.SizeBDiagCursor
                property real far; property real was; property real mid
                onPressed: (e) => { mid = box.x + box.width / 2; far = Math.max(20, mapToItem(r, e.x, e.y).x - mid); was = s.subScale }
                onPositionChanged: (e) => { if (pressed) app.setSetting("subScale", Math.max(50, Math.min(250, was * Math.max(.1, mapToItem(r, e.x, e.y).x - mid) / far))) }
            }
        }
    }
    // Shows when the line is held at the middle
    Rectangle { visible: r.centred; anchors.horizontalCenter: parent.horizontalCenter; width: 1; height: parent.height; color: "#70ffffff" }
}
