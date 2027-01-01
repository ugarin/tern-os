import QtQuick 2.15

// small crisp media glyphs that follow any colour
Canvas {
    id: g

    property string name: "play"
    property color color: "white"

    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    antialiasing: true
    onPaint: {
        var c = getContext("2d"), s = width;
        c.reset();
        c.fillStyle = color;
        c.strokeStyle = color;
        c.lineJoin = "round";
        c.lineWidth = s * 0.09;
        if (name === "play") {
            tri(c, s, s * 0.26, s * 0.52, 1);
        } else if (name === "pause") {
            c.fillRect(s * 0.24, s * 0.16, s * 0.18, s * 0.68);
            c.fillRect(s * 0.58, s * 0.16, s * 0.18, s * 0.68);
        } else if (name === "next") {
            tri(c, s, s * 0.1, s * 0.34, 1);
            tri(c, s, s * 0.5, s * 0.34, 1);
        } else {
            tri(c, s, s * 0.16, s * 0.34, -1);
            tri(c, s, s * 0.56, s * 0.34, -1);
        }
    }

    function tri(c, s, x, w, dir) {
        c.beginPath();
        if (dir > 0) {
            c.moveTo(x, s * 0.2);
            c.lineTo(x + w, s * 0.5);
            c.lineTo(x, s * 0.8);
        } else {
            c.moveTo(x + w, s * 0.2);
            c.lineTo(x, s * 0.5);
            c.lineTo(x + w, s * 0.8);
        }
        c.closePath();
        c.fill();
        c.stroke();
    }

}
