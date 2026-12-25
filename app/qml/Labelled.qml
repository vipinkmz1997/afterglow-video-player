import QtQuick
Item {
    property string label
    property string reading
    width: parent ? parent.width : 300; height: 24
    Text { text: parent.label; color: "white"; font { family: "Glow Text"; pixelSize: 15 } anchors.verticalCenter: parent.verticalCenter }
    Text { text: parent.reading; color: "#b8ffffff"; font { family: "Glow Title"; pixelSize: 16; features: ({ "tnum": 1 }) } anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
}
