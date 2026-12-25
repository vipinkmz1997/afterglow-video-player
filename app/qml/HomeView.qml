import QtQuick
Item {
    id: r
    readonly property var hero: p.history.length ? p.history[0] : null
    readonly property bool fresh: !hero
    readonly property real m: win.width < 760 ? 24 : 48
    readonly property real heroH: fresh ? (p.library.length ? Math.max(440, height * .80) : height) : p.library.length || p.history.length > 1 ? Math.max(420, height * .66) : height
    readonly property int cols: Math.max(2, Math.floor((width - m * 2 + 20) / 268))

    // Until someone scrolls, stay at the top while films and folders arrive above and below.
    property bool scrolled: false
    function settle() { if (!scrolled) Qt.callLater(g.positionViewAtBeginning) }
    Connections { target: g.headerItem; function onHeightChanged() { r.settle() } }
    Connections { target: app; function onLeft() { r.scrolled = false; r.settle() } }
    onHeightChanged: settle()
    GridView {
        id: g; anchors.fill: parent; clip: false; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 600
        leftMargin: r.m - 10; rightMargin: r.m - 10; bottomMargin: 40
        cellWidth: Math.floor((width - leftMargin - rightMargin) / r.cols); cellHeight: (cellWidth - 20) * 9 / 16 + 68
        model: p.library
        onModelChanged: r.settle()
        SmoothWheel { id: wheel; view: g; onTouched: r.scrolled = true }
        onMovementStarted: r.scrolled = true
        delegate: Item { required property var modelData; width: g.cellWidth; height: g.cellHeight; Card { item: modelData; x: 10; width: parent.width - 20; height: parent.height - 16 } }
        header: Item {
            width: g.width - g.leftMargin - g.rightMargin; height: r.heroH + (recent.visible ? recent.height + 40 : 0) + (p.library.length ? 66 : 0)
            // Hero: the last film, exactly where it was left
            Item {
                x: -g.leftMargin; width: g.width; height: r.heroH
                Dusk { anchors.fill: parent; visible: r.fresh || !r.hero.still }
                Image {
                    id: still; anchors.fill: parent; visible: !r.fresh && status === Image.Ready; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; mipmap: true
                    source: r.fresh ? "" : r.hero.still; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 500 } }
                }
                Rectangle { anchors.fill: parent; visible: !r.fresh; gradient: Gradient { GradientStop { position: 0; color: "#70000000" } GradientStop { position: .3; color: "#10000000" } GradientStop { position: 1; color: "#d8000000" } } }
                Rectangle { anchors.fill: parent; visible: !r.fresh; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#a0000000" } GradientStop { position: .6; color: "#00000000" } } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * .3; visible: r.fresh; gradient: Gradient { GradientStop { position: 0; color: "#00100a1c" } GradientStop { position: 1; color: p.library.length ? "#ff0a0812" : "#a0100a1c" } } }
                Column {
                    x: r.m; width: Math.min(820, parent.width - r.m * 2); anchors.bottom: parent.bottom; anchors.bottomMargin: r.fresh ? 56 : 34; spacing: 12
                    Text {
                        width: parent.width; color: "white"; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: .95
                        text: r.fresh ? "Drop a film anywhere" : r.hero.title
                        font { family: "Glow Title"; pixelSize: win.width < 900 ? 56 : 78; letterSpacing: -.5 }
                    }
                    Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; color: "#e0ffffff"; font { family: "Glow Text"; pixelSize: 17 }
                        text: r.fresh ? "Any video or music file plays. Afterglow lights itself from what you watch." : r.hero.detail }
                    Item { width: 1; height: 4 }
                    Strip { visible: !r.fresh && r.hero.pos > 0; width: Math.min(520, parent.width); height: 10; source: r.fresh ? "" : r.hero.bar; at: r.fresh ? 0 : r.hero.pos / Math.max(1, r.hero.dur) }
                    Item { width: 1; height: 2 }
                    Row {
                        spacing: 12
                        PillButton { primary: true; icon: r.fresh ? "folder-open" : "play"; text: r.fresh ? "Open a file" : r.hero.pos > 0 ? "Continue, " + win.left(r.hero.dur - r.hero.pos) + " left" : "Play again"; onClicked: r.fresh ? win.pickFile() : app.openPath(r.hero.path) }
                        PillButton { visible: r.fresh && demo !== ""; icon: "play"; text: "Play the demo"; onClicked: app.openPath(demo) }
                        PillButton { visible: !r.fresh; icon: "folder-open"; text: "Open a file"; onClicked: win.pickFile() }
                    }
                }
            }
            Column {
                id: recent; visible: p.history.length > 1; x: 10; y: r.heroH + 24; width: parent.width - 20; spacing: 16; height: 34 + 16 + rl.height
                Text { text: "Keep watching"; color: "white"; font { family: "Glow Title"; pixelSize: 28 } }
                ListView {
                    id: rl; width: parent.width; height: (g.cellWidth - 20) * 9 / 16 + 56; orientation: ListView.Horizontal; spacing: 20; boundsBehavior: Flickable.StopAtBounds; clip: false; interactive: contentWidth > width
                    model: p.history.slice(1)
                    delegate: Card { required property var modelData; item: modelData; width: g.cellWidth - 20; height: rl.height; canRemove: true; onRemoved: app.forget(modelData.path) }
                }
            }
            Text { visible: p.library.length > 0; x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; text: "Your videos"; color: "white"; font { family: "Glow Title"; pixelSize: 28 } }
            Text { visible: p.library.length > 0; anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 20 } text: "Add a folder"; color: fh.hovered ? "white" : "#b0ffffff"; font { family: "Glow Text Strong"; pixelSize: 14 } Hover { id: fh } TapHandler { onTapped: win.pickFolder() } }
        }
    }
    Rectangle { width: 4; radius: 2; anchors.right: parent.right; anchors.rightMargin: 4; color: "#70ffffff"; visible: g.contentHeight > g.height * 1.05; opacity: g.moving || sb.running ? 1 : .35
        y: g.visibleArea.yPosition * g.height + 4; height: Math.max(30, g.visibleArea.heightRatio * g.height - 8); NumberAnimation { id: sb } }
    Rectangle { width: parent.width; height: 90; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0, 0, 0, Math.min(.75, (g.contentY - g.originY) / 300)) } GradientStop { position: 1; color: "#00000000" } } }
    Row {
        x: r.m; y: 16; spacing: 22
        Text { text: "Afterglow"; color: "white"; font { family: "Glow Title"; pixelSize: 25 } }
    }
    Row {
        anchors { right: parent.right; rightMargin: 158 } y: 8; spacing: 2
        IconButton { icon: "folder-open"; tip: "Open files"; keys: "Ctrl+O"; tipBelow: true; onClicked: win.pickFile() }
        IconButton { icon: "folder-plus"; tip: "Add a folder to your library"; tipBelow: true; onClicked: win.pickFolder() }
        IconButton { icon: "link-simple"; tip: "Open a link"; keys: "Ctrl+U"; tipBelow: true; onClicked: win.linkOpen = true }
        IconButton { icon: "keyboard"; tip: "Keyboard shortcuts"; keys: "?"; tipBelow: true; onClicked: win.keysOpen = true }
    }
}
