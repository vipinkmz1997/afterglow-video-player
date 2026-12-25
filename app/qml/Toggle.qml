import QtQuick
Item {
    id: r
    property string label
    property string note
    property bool on
    signal flipped(bool v)
    width: parent ? parent.width : 300; height: note ? 54 : 42
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox; Accessible.name: label; Accessible.checked: on
    Keys.onReturnPressed: flipped(!on)
    Column {
        anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; spacing: 2
        Text { text: r.label; color: "white"; font { family: "Glow Text"; pixelSize: 15 } }
        Text { visible: text !== ""; text: r.note; color: "#a8ffffff"; width: parent.width; wrapMode: Text.WordWrap; font { family: "Glow Text"; pixelSize: 13 } }
    }
    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 40; height: 24; radius: 12; color: r.on ? win.accent : "#38ffffff"; Behavior on color { ColorAnimation { duration: 150 } }
        border.width: r.activeFocus ? 2 : 0; border.color: "white"
        Rectangle { width: 18; height: 18; radius: 9; y: 3; x: r.on ? 19 : 3; color: r.on ? "#201420" : "white"; Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
    }
    Hover {}
    TapHandler { onTapped: r.flipped(!r.on) }
}
