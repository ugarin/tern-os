import Qt.labs.folderlistmodel 2.15
import Qt.labs.platform 1.1 as Labs
import QtGraphicalEffects 1.15
import QtQuick 2.15

Tile {
    id: t

    property int i: 0

    FolderListModel {
        id: fm

        folder: Labs.StandardPaths.writableLocation(Labs.StandardPaths.PicturesLocation)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.PNG"]
        showDirs: false
    }

    Timer {
        interval: 30000
        running: fm.count > 1
        repeat: true
        onTriggered: t.i = (t.i + 1) % fm.count
    }

    Image {
        id: im

        anchors.fill: parent
        anchors.margins: -15 * t.u
        visible: false
        source: fm.count ? fm.get(Math.min(t.i, fm.count - 1), "fileURL") : "file:///usr/share/wallpapers/TernDusk/contents/screenshot.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 700
    }

    Rectangle {
        id: mk

        anchors.fill: im
        radius: 12 * t.u
        visible: false
    }

    OpacityMask {
        anchors.fill: im
        source: im
        maskSource: mk
    }

    Text {
        visible: fm.count === 0
        anchors.bottom: parent.bottom
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Add pictures to your Pictures folder"
        color: "white"
        style: Text.Raised
        styleColor: "#80000000"
        font.pixelSize: 12 * t.u
        font.weight: Font.DemiBold
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (fm.count) {
                t.i = (t.i + 1) % fm.count;
            }
        }
    }

}
