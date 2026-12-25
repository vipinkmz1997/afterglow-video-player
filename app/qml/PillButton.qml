import QtQuick
Rectangle {
    id: b
    property string text
    property string icon
    property bool primary: false
    signal clicked()
    width: row.width + 40; height: 44; radius: 22
    color: primary ? (h.hovered ? "#ffffff" : "#fff1e4") : Qt.rgba(1, 1, 1, h.hovered ? .22 : .13)
    scale: t.pressed ? .97 : 1
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: win.accent
    Accessible.role: Accessible.Button; Accessible.name: text
    Keys.onReturnPressed: clicked()
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90 } }
    Row {
        id: row; anchors.centerIn: parent; spacing: 9
        Icon { visible: b.icon !== ""; name: b.icon; px: 17; anchors.verticalCenter: parent.verticalCenter; layer.enabled: b.primary; layer.effect: Tint { tint: "#2a1526" } }
        Text { text: b.text; color: b.primary ? "#2a1526" : "white"; font { family: "Glow Text Strong"; pixelSize: 15 } anchors.verticalCenter: parent.verticalCenter }
    }
    Hover { id: h }
    TapHandler { id: t; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: b.clicked() }
}
