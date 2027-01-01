import QtQuick 2.15

Image {
    property string name
    property real size: 24

    width: size
    height: size
    sourceSize: Qt.size(size * 2, size * 2)
    source: name ? "image://icon/" + name + (Th.dark ? "?d" : "") : ""
    smooth: true
    mipmap: true
}
