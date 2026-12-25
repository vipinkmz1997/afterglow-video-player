import QtQuick
Image {
    property string name
    property real px: 20
    source: name ? "../icons/" + name + ".svg" : ""
    width: px; height: px
    sourceSize: Qt.size(px * 2, px * 2)
    mipmap: true
}
