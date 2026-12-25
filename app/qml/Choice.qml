import QtQuick
// One of a few: options = [{v, t}]
Row {
    id: r
    property var options: []
    property var value
    signal picked(var v)
    spacing: 6
    Repeater {
        model: r.options
        Rectangle {
            required property var modelData
            readonly property bool sel: r.value === modelData.v
            width: (r.width - r.spacing * (r.options.length - 1)) / r.options.length; height: 34; radius: 10
            color: sel ? "#f4ffffff" : hh.hovered ? "#2effffff" : "#1cffffff"
            Behavior on color { ColorAnimation { duration: 120 } }
            activeFocusOnTab: true; border.width: activeFocus ? 2 : 0; border.color: win.accent
            Keys.onReturnPressed: r.picked(modelData.v)
            Text { anchors.centerIn: parent; text: modelData.t; color: parent.sel ? "#1a1220" : "white"; font { family: parent.sel ? "Glow Text Strong" : "Glow Text"; pixelSize: 13 } }
            Hover { id: hh }
            TapHandler { onTapped: r.picked(modelData.v) }
        }
    }
}
