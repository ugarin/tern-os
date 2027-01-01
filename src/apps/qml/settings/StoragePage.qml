import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    function gb(n) { return n >= 100 ? n.toFixed(0) + " GB" : n >= 1 ? n.toFixed(1) + " GB" : Math.round(n * 1000) + " MB" }

    title: "Storage and backup"
    onVisibleChanged: if (visible) be.storage()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "storage" && r.disks) p.s = r
            if (tag === "storage-change") { toast.show(r.msg, r.ok); be.storage() }
            if (tag === "admin:clean") be.storage()
        }
    }
    Card {
        Tx { visible: !p.s; text: "Measuring…"; color: Th.dim }
        Repeater {
            model: p.s ? p.s.disks : []
            Column {
                width: parent.width
                spacing: 6
                bottomPadding: 6
                Row {
                    width: parent.width
                    Tx { width: parent.width - 220; text: modelData.name + (modelData.usb ? " (USB)" : ""); font.weight: Font.Medium; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                    Tx { width: 220; horizontalAlignment: Text.AlignRight; text: p.gb(modelData.size - modelData.used) + " free of " + p.gb(modelData.size); color: Th.dim; font.pixelSize: 13 }
                }
                Bar { width: parent.width; value: modelData.used / modelData.size; fill: modelData.used / modelData.size > .9 ? Th.bad : Th.accent }
            }
        }
    }
    Card {
        Tx { text: "Make room"; font.weight: Font.Bold }
        Rw { icon: "user-trash"; title: "Trash"; sub: p.s ? p.gb(p.s.trash) : ""; Btn { text: "Empty"; enabled: !!p.s && p.s.trash > .0001; danger: true; onClicked: be.emptyTrash() } }
        Rw { icon: "tern-updates"; title: "Leftovers from updates"; sub: "Old downloads, unused packages and logs"; Btn { text: "Clean up"; busy: w.busy === "clean"; onClicked: w.admin(["clean"]) } }
        Rw { icon: "filelight"; title: "See what takes the space"; Btn { text: "Open Disk Map"; onClicked: be.launch("filelight") } }
        Rw { icon: "tern-toolbox"; title: "Find files you have twice"; Btn { text: "Open"; onClicked: be.launch("tern-toolbox dupes") } }
    }
    Card {
        Tx { text: "Keep a copy"; font.weight: Font.Bold }
        Rw { icon: "deja-dup"; title: "Back up your files"; sub: "To a USB disk, another PC or cloud storage, on a schedule"; Btn { text: "Set up"; primary: true; onClicked: be.launch("deja-dup") } }
        Rw { icon: "timeshift"; title: "Restore points"; sub: "Snapshots of the system itself, to undo a bad update"; Btn { text: "Open"; onClicked: be.launch("timeshift-launcher") } }
        Rw { icon: "drive-removable-media"; title: "Format, encrypt or test a disk"; Btn { text: "Open Disks"; onClicked: be.launch("gnome-disks") } }
    }
}
