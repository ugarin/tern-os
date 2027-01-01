import QtQuick 2.15

// Pinstripes, two pixels on and two off
Item {
    id: stripes

    clip: true

    Column {
        spacing: 2

        Repeater {
            model: Math.max(0, Math.ceil(stripes.height / 4))

            Rectangle {
                width: 4000
                height: 2
                color: Th.stripe
            }
        }
    }
}
