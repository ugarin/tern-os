import sys

p = sys.argv[1]
s = open(p).read()
if 'tern: motion' not in s:
    a = """            source: model.decoration
        }"""
    assert a in s, 'Task.qml changed'
    s = s.replace(
        a,
        """            source: model.decoration
            // tern: motion
            transformOrigin: plasmoid.location === PlasmaCore.Types.LeftEdge ? Item.Left : plasmoid.location === PlasmaCore.Types.RightEdge ? Item.Right : plasmoid.location === PlasmaCore.Types.TopEdge ? Item.Top : Item.Bottom
            scale: task.pressed ? 0.92 : task.highlighted ? 1.17 : 1
            Behavior on scale { NumberAnimation { duration: 170 * Math.min(1, PlasmaCore.Units.longDuration / 200); easing.type: Easing.OutBack } }
            transform: Translate { id: hop }
            SequentialAnimation { running: model.IsStartup === true && PlasmaCore.Units.longDuration > 100; loops: Animation.Infinite; alwaysRunToEnd: true
                NumberAnimation { target: hop; property: "y"; to: -icon.height * 0.32; duration: 260; easing.type: Easing.OutQuad }
                NumberAnimation { target: hop; property: "y"; to: 0; duration: 260; easing.type: Easing.InQuad } }
        }""",
        1,
    )
    s = s.replace("active: model.IsStartup === true\n", "active: false\n", 1)
    open(p, 'w').write(s)
