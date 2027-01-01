import QtQuick 2.15
import QtQuick.Controls 2.15
Flickable { id: p; property string title; property string sub; default property alias data_: col.data; contentHeight: col.height + 60; clip: true; boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: p.contentHeight > p.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
    onVisibleChanged: if (visible && Th.motion) enter.restart()
    ParallelAnimation { id: enter; NumberAnimation { target: col; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic } NumberAnimation { target: slide; property: "y"; from: 26; to: 0; duration: 380; easing.type: Easing.OutCubic } }
    Column { id: col; transform: Translate { id: slide }
        populate: Transition { id: pt; enabled: Th.motion; SequentialAnimation { PropertyAction { property: "opacity"; value: 0 } PauseAnimation { duration: Math.min(420, pt.ViewTransition.index*55) } ParallelAnimation { NumberAnimation { property: "opacity"; to: 1; duration: 260 } NumberAnimation { property: "y"; from: pt.ViewTransition.destination.y + 22; duration: 360; easing.type: Easing.OutCubic } } } }
        move: Transition { enabled: Th.motion; NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 120 } }
        add: Transition { enabled: Th.motion; NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 } }
        x: Math.max(28, (p.width - 760)/2); y: 24; width: Math.min(760, p.width - 56); spacing: 14
        Tx { text: p.title; font.pixelSize: 27; font.weight: Font.Bold; width: parent.width } Tx { visible: text !== ""; text: p.sub; color: Th.dim; width: parent.width; bottomPadding: 4 } } }
