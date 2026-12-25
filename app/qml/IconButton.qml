import QtQuick
Item {
    id: b
    property string icon
    property string tip
    property string keys
    property real px: 21
    property bool on: false
    property bool enabled2: true
    property bool tipBelow: false
    signal clicked()
    width: 42; height: 42
    opacity: enabled2 ? 1 : .32
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Keys.onReturnPressed: clicked()
    Rectangle {
        anchors.fill: parent; radius: width / 2
        color: b.on ? Qt.alpha(win.accent, .24) : "#ffffff"
        opacity: b.on ? 1 : t.pressed ? .22 : h.hovered && b.enabled2 ? .13 : 0
        border.width: b.activeFocus ? 2 : 0; border.color: "white"
        Behavior on opacity { NumberAnimation { duration: 110 } }
    }
    Icon { anchors.centerIn: parent; name: b.icon; px: b.px; scale: t.pressed ? .88 : 1; Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } } }
    Rectangle { visible: b.on; width: 4; height: 4; radius: 2; color: win.accent; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 } }
    Hover { id: h; enabled: b.enabled2 }
    TapHandler { id: t; enabled: b.enabled2; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: b.clicked() }
    Timer { id: wait; interval: 420; running: h.hovered && !t.pressed && b.tip !== ""; onTriggered: win.showTip(b, b.tip, b.keys, b.tipBelow) }
    Connections { target: h; function onHoveredChanged() { if (!h.hovered) win.hideTip(b) } }
    Connections { target: t; function onPressedChanged() { if (t.pressed) win.hideTip(b) } }
}
