import QtQuick
Item {
    id: c
    required property var item
    property string art: item.still || item.poster
    property bool progress: item.dur > 0 && item.pos > 0
    signal removed()
    property bool canRemove: false
    readonly property bool hot: hh.hovered || activeFocus
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: item.title
    Keys.onReturnPressed: app.openPath(item.path)
    Component.onCompleted: if (!art && !item.audio) app.wantPoster(item.path, item.key)
    Connections { target: app; function onPosterReady(k) { if (k === c.item.key && !c.art) c.art = app.picture(k, "poster.jpg") } }
    ShaderEffect {
        id: pic
        width: parent.width; height: width * 9 / 16
        property var src: img
        property size size: Qt.size(width, height)
        property size srcSize: img.status === Image.Ready ? img.sourceSize : Qt.size(160, 90)
        property real radius: 12
        property real zoom: c.hot ? 1.05 : 1
        property real shade: c.progress ? .35 : 0
        Behavior on zoom { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
        fragmentShader: "../shaders/card.frag.qsb"
        opacity: img.status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 260 } }
        Image { id: img; visible: false; width: 1; height: 1; asynchronous: true; source: c.art }
    }
    Rectangle { anchors.fill: pic; radius: 12; color: "#16ffffff"; visible: pic.opacity < 1; Icon { anchors.centerIn: parent; name: c.item.audio ? "music-notes" : "film-strip"; px: 30; opacity: .4 } }
    Rectangle { anchors.fill: pic; radius: 12; color: "transparent"; border.width: 2; border.color: "white"; opacity: c.hot ? .85 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    Rectangle {
        anchors.centerIn: pic; width: 52; height: 52; radius: 26; color: "#f6ffffff"; opacity: c.hot ? 1 : 0; scale: c.hot ? 1 : .8
        Behavior on opacity { NumberAnimation { duration: 140 } } Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        Icon { name: "play"; px: 22; anchors.centerIn: parent; anchors.horizontalCenterOffset: 1; layer.enabled: true; layer.effect: Tint { tint: "#1a1220" } }
    }
    // Where you left off, drawn in the film's own colours
    Strip { visible: c.progress; anchors { left: pic.left; right: pic.right; bottom: pic.bottom; margins: 10 } height: 6; source: c.item.bar; at: c.item.pos / Math.max(1, c.item.dur) }
    Text { id: t1; anchors { top: pic.bottom; topMargin: 10; left: parent.left; right: parent.right } text: c.item.title; elide: Text.ElideRight; color: "white"; font { family: "Glow Text Strong"; pixelSize: 15 } }
    Text {
        anchors { top: t1.bottom; topMargin: 2; left: parent.left; right: parent.right } elide: Text.ElideRight; color: "#a8ffffff"; font { family: "Glow Text"; pixelSize: 13 }
        text: c.progress ? win.left(c.item.dur - c.item.pos) + " left" : c.item.done ? "Watched" : (c.item.detail || c.item.folder)
    }
    HoverHandler { id: hh; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: app.openPath(c.item.path) }
    IconButton { visible: c.canRemove && c.hot; anchors { right: pic.right; top: pic.top; margins: 6 } width: 32; height: 32; px: 14; icon: "x"; tip: "Remove from this list"; onClicked: c.removed()
        Rectangle { z: -1; anchors.fill: parent; radius: 16; color: "#90000000" } }
}
