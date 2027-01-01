import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.private.kicker 0.1 as Kicker

Item {
    id: root

    readonly property bool vertical: plasmoid.formFactor === PlasmaCore.Types.Vertical
    property alias rootModel: rootModel
    property alias runner: runnerModel
    property string query: ""

    Plasmoid.icon: plasmoid.configuration.icon
    Plasmoid.preferredRepresentation: Plasmoid.compactRepresentation
    Component.onCompleted: plasmoid.activationTogglesExpanded = true

    Kicker.RootModel {
        id: rootModel

        autoPopulate: false
        appletInterface: plasmoid
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showRecentContacts: false
        showPowerSession: false
        showFavoritesPlaceholder: true
        Component.onCompleted: {
            favoritesModel.initForClient("org.tern.launcher.favorites");
            if (!plasmoid.configuration.seeded) {
                if (favoritesModel.count < 1)
                    favoritesModel.portOldFavorites(["applications:firefox.desktop", "applications:org.kde.dolphin.desktop", "applications:tern-settings.desktop", "applications:org.kde.discover.desktop", "applications:libreoffice-writer.desktop", "applications:libreoffice-calc.desktop", "applications:libreoffice-impress.desktop", "applications:thunderbird.desktop", "applications:vlc.desktop", "applications:org.kde.elisa.desktop", "applications:org.kde.gwenview.desktop", "applications:org.kde.kamoso.desktop", "applications:org.kde.konsole.desktop", "applications:tern-toolbox.desktop", "applications:tern-run.desktop", "applications:org.kde.kcalc.desktop", "applications:org.kde.kolourpaint.desktop", "applications:org.kde.spectacle.desktop"]);

                plasmoid.configuration.seeded = true;
            }
        }
    }

    Kicker.RunnerModel {
        id: runnerModel

        appletInterface: plasmoid
        mergeResults: true
        favoritesModel: rootModel.favoritesModel
        query: root.query
    }

    Plasmoid.compactRepresentation: MouseArea {
        id: compact

        property bool was: false

        hoverEnabled: true
        readonly property real want: plasmoid.configuration.label && !root.vertical ? height + word.implicitWidth + 16 : height + 4
        Layout.minimumWidth: root.vertical ? 0 : want
        Layout.maximumWidth: root.vertical ? Infinity : want
        Layout.minimumHeight: root.vertical ? width : 0
        onPressed: was = plasmoid.expanded
        onClicked: plasmoid.expanded = !was

        Text {
            id: word

            visible: text !== "" && !root.vertical
            x: parent.height + 2
            anchors.verticalCenter: parent.verticalCenter
            text: plasmoid.configuration.label
            color: PlasmaCore.Theme.textColor
            font.pixelSize: 15
            font.bold: true
            font.italic: true
        }

        PlasmaCore.IconItem {
            x: word.visible ? 2 : (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.width, parent.height) - (parent.height > 40 ? 6 : 4)
            height: width
            source: plasmoid.configuration.icon
            usesPlasmaTheme: false
            active: compact.containsMouse
            roundToIconSize: false
            scale: compact.pressed ? 0.88 : compact.containsMouse ? 1.06 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: 130
                    easing.type: Easing.OutBack
                }

            }

        }

    }

    Plasmoid.fullRepresentation: Start {
        app: root
    }

}
