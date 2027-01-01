import json, os, sys

O = sys.argv[1]
for id, name, desc, icon, tile, w, h in (
    ('clock', 'Clock', 'Analog clock with date', 'kclock', 'ClockTile', 10, 10),
    ('weather', 'Weather', 'Live forecast for your city', 'tern-weather', 'WeatherTile', 10, 10),
    ('calendar', 'Calendar', 'The month at a glance', 'tern-calendar', 'CalendarTile', 10, 10),
    ('system', 'System rings', 'CPU, memory, disk and battery', 'system-monitor', 'SystemTile', 10, 10),
    ('music', 'Now playing', 'Control any music or video player', 'elisa', 'MusicTile', 20, 10),
    ('photos', 'Photos', 'Slideshow of your Pictures folder', 'photos', 'PhotosTile', 10, 10),
    ('notes', 'Sticky note', 'A note that stays on your desktop', 'tern-notes', 'NotesTile', 10, 10),
    (
        'sliders',
        'Volume and brightness',
        'Two sliders that are always there',
        'tern-control',
        'SlidersTile',
        10,
        10,
    ),
):
    d = f'{O}/org.tern.{id}'
    os.makedirs(d + '/contents/ui', exist_ok=True)
    json.dump(
        {
            "KPlugin": {
                "Id": f"org.tern.{id}",
                "Name": f"Tern {name}",
                "Description": desc,
                "Icon": icon,
                "Category": "Tern",
                "ServiceTypes": ["Plasma/Applet"],
                "License": "GPL-3.0-or-later",
                "EnabledByDefault": True,
                "Version": "1.0",
                "Authors": [{"Name": "Tern OS"}],
            },
            "X-Plasma-API": "declarativeappletscript",
            "X-Plasma-MainScript": "ui/main.qml",
        },
        open(d + '/metadata.json', 'w'),
        indent=1,
    )
    extra = {'weather': 'onClicked: exec.connectSource("tern-weather")'}.get(id, '')
    compact = {
        'weather': '    Plasmoid.compactRepresentation: WeatherMini { onClicked: plasmoid.expanded = !plasmoid.expanded }',
        'music': '    Player { id: pl }\n    Plasmoid.status: bar && !pl.on ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus\n    Plasmoid.compactRepresentation: MusicMini { onOpen: plasmoid.expanded = !plasmoid.expanded }',
    }.get(id, '')
    if id == 'notes':
        os.makedirs(d + '/contents/config', exist_ok=True)
        open(d + '/contents/config/main.xml', 'w').write(
            '<?xml version="1.0" encoding="UTF-8"?>\n<kcfg xmlns="http://www.kde.org/standards/kcfg/1.0"><kcfgfile name=""/><group name="General"><entry name="note" type="String"><default></default></entry></group></kcfg>\n'
        )
        extra = 'note: plasmoid.configuration.note; onEdited: plasmoid.configuration.note = text'
    open(d + '/contents/ui/main.qml', 'w').write(f'''import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.core 2.0 as PlasmaCore
import org.tern.widgets 1.0
Item {{
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    readonly property bool bar: [PlasmaCore.Types.Horizontal, PlasmaCore.Types.Vertical].includes(plasmoid.formFactor)
    Plasmoid.preferredRepresentation: bar ? Plasmoid.compactRepresentation : Plasmoid.fullRepresentation
{compact}
    PlasmaCore.DataSource {{ id: exec; engine: "executable"; onNewData: disconnectSource(sourceName) }}
    Plasmoid.fullRepresentation: {tile} {{
        Layout.minimumWidth: 110; Layout.minimumHeight: 110
        Layout.preferredWidth: bar ? 368 : {w*17}; Layout.preferredHeight: {h*17}
        {extra}
    }}
}}
''')
