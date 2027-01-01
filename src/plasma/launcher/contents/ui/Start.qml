import QtQuick 2.15
import QtQuick.Controls 2.15 as C
import QtQuick.Layouts 1.15
import org.kde.kcoreaddons 1.0 as KCoreAddons
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.private.sessions 2.0 as Sessions

FocusScope {
    id: s

    property Item app
    property bool all: false
    readonly property bool searching: field.text.length > 0
    readonly property color ink: PlasmaCore.Theme.textColor
    readonly property color dim: Qt.rgba(ink.r, ink.g, ink.b, 0.6)
    readonly property color soft: Qt.rgba(ink.r, ink.g, ink.b, 0.075)
    readonly property int cols: 6

    signal reveal()

    function launch(view, i) {
        if (view.model && i >= 0 && i < view.count) {
            view.model.trigger(i, "", null);
            plasmoid.expanded = false;
        }
    }

    Layout.minimumWidth: 620
    Layout.preferredWidth: 620
    Layout.maximumWidth: 620
    Layout.minimumHeight: 560
    Layout.preferredHeight: 620
    Layout.maximumHeight: 700
    focus: true

    Sessions.SessionManagement {
        id: sm
    }

    KCoreAddons.KUser {
        id: user
    }

    PlasmaCore.DataSource {
        id: exec

        function run(c) {
            connectSource(c);
            plasmoid.expanded = false;
        }

        engine: "executable"
        onNewData: disconnectSource(sourceName)
    }

    Connections {
        function onExpandedChanged() {
            if (plasmoid.expanded) {
                field.text = "";
                s.all = false;
                field.forceActiveFocus();
                grid.currentIndex = -1;
                s.reveal();
            }
        }

        target: plasmoid
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        PC3.TextField {
            id: field

            Layout.fillWidth: true
            Layout.preferredHeight: 42
            focus: true
            font.pixelSize: 15
            leftPadding: 42
            placeholderText: "Search apps, files, settings or do maths"
            placeholderTextColor: s.dim
            color: s.ink
            onTextChanged: app.query = text
            Keys.onPressed: {
                var v = s.searching ? results : grid;
                if (event.key === Qt.Key_Escape) {
                    if (s.searching)
                        field.text = "";
                    else
                        plasmoid.expanded = false;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    s.launch(v, Math.max(0, v.currentIndex));
                } else if (event.key === Qt.Key_Down) {
                    if (s.searching)
                        v.incrementCurrentIndex();
                    else
                        v.currentIndex = v.currentIndex < 0 ? 0 : Math.min(v.count - 1, v.currentIndex + s.cols);
                } else if (event.key === Qt.Key_Up) {
                    if (s.searching)
                        v.decrementCurrentIndex();
                    else
                        v.currentIndex = Math.max(0, v.currentIndex - s.cols);
                } else if (!s.searching && event.key === Qt.Key_Right)
                    v.currentIndex = Math.min(v.count - 1, v.currentIndex + 1);
                else if (!s.searching && event.key === Qt.Key_Left)
                    v.currentIndex = Math.max(0, v.currentIndex - 1);
                else
                    return ;
                event.accepted = true;
            }

            PlasmaCore.IconItem {
                x: 13
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: "search"
                opacity: 0.7
            }

            background: Rectangle {
                radius: 21
                color: s.soft
                border.width: field.activeFocus ? 1.5 : 0
                border.color: PlasmaCore.Theme.highlightColor
            }

        }

        RowLayout {
            visible: !s.searching
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 4

            Text {
                text: s.all ? "All apps" : "Pinned"
                color: s.ink
                font.pixelSize: 15
                font.weight: Font.Bold
                Layout.fillWidth: true
            }

            Rectangle {
                implicitWidth: bt.implicitWidth + 26
                implicitHeight: 28
                radius: 14
                color: bm.containsMouse ? Qt.rgba(s.ink.r, s.ink.g, s.ink.b, 0.14) : s.soft

                Text {
                    id: bt

                    anchors.centerIn: parent
                    text: s.all ? "‹  Pinned" : "All apps  ›"
                    color: s.ink
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: bm

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        s.all = !s.all;
                        grid.currentIndex = -1;
                    }
                }

            }

        }

        PC3.ScrollView {
            visible: !s.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

            GridView {
                id: grid

                clip: true
                cellWidth: Math.floor((s.width - 40) / s.cols)
                cellHeight: 98
                currentIndex: -1
                boundsBehavior: Flickable.StopAtBounds
                cacheBuffer: 400
                model: s.all ? (app.rootModel.count > 1 ? app.rootModel.modelForRow(1) : null) : app.rootModel.favoritesModel

                delegate: MouseArea {
                    id: cell

                    readonly property bool cur: GridView.isCurrentItem

                    function drop() {
                        if (PlasmaCore.Units.longDuration < 130 || index > 40) {
                            opacity = 1;
                            ty.y = 0;
                            return ;
                        }
                        opacity = 0;
                        ty.y = 18;
                        intro.restart();
                    }

                    width: grid.cellWidth
                    height: grid.cellHeight
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    Component.onCompleted: drop()
                    onEntered: grid.currentIndex = index
                    onClicked: mouse.button === Qt.RightButton ? menu.show(grid.model, index, model, this) : s.launch(grid, index)

                    SequentialAnimation {
                        id: intro

                        PauseAnimation {
                            duration: Math.min(300, (index % 6) * 18 + Math.floor(index / 6) * 42)
                        }

                        ParallelAnimation {
                            NumberAnimation {
                                target: cell
                                property: "opacity"
                                to: 1
                                duration: 170
                            }

                            NumberAnimation {
                                target: ty
                                property: "y"
                                to: 0
                                duration: 300
                                easing.type: Easing.OutBack
                            }

                        }

                    }

                    Connections {
                        function onReveal() {
                            cell.drop();
                        }

                        target: s
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 14
                        color: s.ink
                        opacity: parent.pressed ? 0.16 : parent.cur ? 0.09 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 90
                            }

                        }

                    }

                    PlasmaCore.IconItem {
                        id: ic

                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        width: 48
                        height: 48
                        source: model.decoration
                        usesPlasmaTheme: false
                        scale: parent.pressed ? 0.86 : parent.cur ? 1.1 : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: 170
                                easing.type: Easing.OutBack
                            }

                        }

                    }

                    Text {
                        anchors.top: ic.bottom
                        anchors.topMargin: 6
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 6
                        text: model.display || ""
                        color: s.ink
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                        lineHeight: 0.92
                    }

                    transform: Translate {
                        id: ty
                    }

                }

            }

        }

        PC3.ScrollView {
            visible: s.searching
            Layout.fillWidth: true
            Layout.fillHeight: true
            PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

            ListView {
                id: results

                clip: true
                model: s.searching && app.runner.count ? app.runner.modelForRow(0) : null
                boundsBehavior: Flickable.StopAtBounds
                spacing: 2
                highlightMoveDuration: 0
                section.property: "group"
                onCountChanged: currentIndex = 0

                Text {
                    visible: results.count === 0
                    anchors.centerIn: parent
                    text: "No results yet"
                    color: s.dim
                    font.pixelSize: 14
                }

                section.delegate: Text {
                    text: section
                    color: s.dim
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    topPadding: 8
                    bottomPadding: 4
                    leftPadding: 8
                }

                delegate: MouseArea {
                    readonly property bool cur: ListView.isCurrentItem

                    width: results.width - 10
                    height: 48
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onEntered: results.currentIndex = index
                    onClicked: mouse.button === Qt.RightButton ? menu.show(results.model, index, model, this) : s.launch(results, index)

                    Rectangle {
                        anchors.fill: parent
                        radius: 11
                        color: parent.cur ? PlasmaCore.Theme.highlightColor : "transparent"
                    }

                    PlasmaCore.IconItem {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        source: model.decoration
                        usesPlasmaTheme: false
                    }

                    Column {
                        x: 54
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 64

                        Text {
                            width: parent.width
                            text: model.display || ""
                            elide: Text.ElideRight
                            color: parent.parent.cur ? "white" : s.ink
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            visible: text.length
                            text: model.description || ""
                            elide: Text.ElideRight
                            color: parent.parent.cur ? Qt.rgba(1, 1, 1, 0.8) : s.dim
                            font.pixelSize: 11
                        }

                    }

                }

            }

        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: s.soft
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 6

            MouseArea {
                implicitWidth: ur.width + 16
                implicitHeight: 40
                hoverEnabled: true
                onClicked: exec.run("tern-settings users")

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: s.ink
                    opacity: parent.containsMouse ? 0.1 : 0
                }

                Row {
                    id: ur

                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Rectangle {
                        width: 30
                        height: 30
                        radius: 15
                        color: PlasmaCore.Theme.highlightColor

                        Text {
                            anchors.centerIn: parent
                            text: (user.fullName || user.loginName || "T").charAt(0).toUpperCase()
                            color: "white"
                            font.pixelSize: 15
                            font.weight: Font.Bold
                        }

                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: user.fullName || user.loginName
                        color: s.ink
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                }

            }

            Item {
                Layout.fillWidth: true
            }

            Btn {
                icon: "folder-documents-symbolic"
                tip: "Documents"
                onClicked: exec.run("xdg-open \"$(xdg-user-dir DOCUMENTS)\"")
            }

            Btn {
                icon: "folder-download-symbolic"
                tip: "Downloads"
                onClicked: exec.run("xdg-open \"$(xdg-user-dir DOWNLOAD)\"")
            }

            Btn {
                icon: "configure"
                tip: "Control Panel"
                onClicked: exec.run("tern-settings")
            }

            Rectangle {
                width: 1
                height: 22
                color: s.soft
            }

            Btn {
                icon: "system-lock-screen"
                tip: "Lock"
                onClicked: {
                    plasmoid.expanded = false;
                    sm.lock();
                }
            }

            Btn {
                icon: "system-suspend"
                tip: "Sleep"
                visible: sm.canSuspend
                onClicked: {
                    plasmoid.expanded = false;
                    sm.suspend();
                }
            }

            Btn {
                icon: "system-switch-user"
                tip: "Switch user"
                visible: sm.canSwitchUser
                onClicked: {
                    plasmoid.expanded = false;
                    sm.switchUser();
                }
            }

            Btn {
                icon: "system-reboot"
                tip: "Restart"
                onClicked: {
                    plasmoid.expanded = false;
                    sm.requestReboot();
                }
            }

            Btn {
                icon: "system-shutdown"
                tip: "Shut down"
                onClicked: {
                    plasmoid.expanded = false;
                    sm.requestShutdown();
                }
            }

            component Btn: MouseArea {
                property string icon
                property string tip

                implicitWidth: 38
                implicitHeight: 38
                hoverEnabled: true
                PC3.ToolTip.text: tip
                PC3.ToolTip.visible: containsMouse
                PC3.ToolTip.delay: 500

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: s.ink
                    opacity: parent.pressed ? 0.18 : parent.containsMouse ? 0.1 : 0
                }

                PlasmaCore.IconItem {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    source: parent.icon
                }

            }

        }

    }

    PC3.Menu {
        id: menu

        property var m
        property int row
        property string fav
        property var acts: []

        function show(mod, i, data, item) {
            m = mod;
            row = i;
            fav = data.favoriteId || "";
            var a = data.hasActionList ? data.actionList : [], out = [];
            for (var k = 0; k < a.length; k++) if (a[k].text && a[k].type !== "title" && a[k].type !== "separator" && a[k].actionId) {
                out.push(a[k]);
            }
            acts = out;
            popup(item, 20, 30);
        }

        PC3.MenuItem {
            visible: menu.fav.length > 0
            height: visible ? implicitHeight : 0
            text: visible && app.rootModel.favoritesModel.isFavorite(menu.fav) ? "Unpin from Start" : "Pin to Start"
            icon.name: "pin"
            onTriggered: app.rootModel.favoritesModel.isFavorite(menu.fav) ? app.rootModel.favoritesModel.removeFavorite(menu.fav) : app.rootModel.favoritesModel.addFavorite(menu.fav)
        }

        Instantiator {
            model: menu.acts
            onObjectAdded: menu.insertItem(index + 1, object)
            onObjectRemoved: menu.removeItem(object)

            PC3.MenuItem {
                text: modelData.text
                icon.name: typeof modelData.icon === "string" ? modelData.icon : ""
                onTriggered: {
                    menu.m.trigger(menu.row, modelData.actionId, modelData.actionArgument);
                    plasmoid.expanded = false;
                }
            }

        }

    }

}
