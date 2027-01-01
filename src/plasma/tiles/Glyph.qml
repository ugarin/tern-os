import QtQuick 2.15
Canvas { // small crisp media glyphs that follow any colour
    id: g; property string name: "play"; property color color: "white"; onNameChanged: requestPaint(); onColorChanged: requestPaint(); onWidthChanged: requestPaint(); antialiasing: true
    onPaint: { var c = getContext("2d"), s = width; c.reset(); c.fillStyle = color; c.strokeStyle = color; c.lineJoin = "round"; c.lineWidth = s*.09
        function tri(x, w, dir) { c.beginPath(); if (dir > 0) { c.moveTo(x, s*.2); c.lineTo(x+w, s*.5); c.lineTo(x, s*.8) } else { c.moveTo(x+w, s*.2); c.lineTo(x, s*.5); c.lineTo(x+w, s*.8) } c.closePath(); c.fill(); c.stroke() }
        if (name === "play") tri(s*.26, s*.52, 1); else if (name === "pause") { c.fillRect(s*.24, s*.16, s*.18, s*.68); c.fillRect(s*.58, s*.16, s*.18, s*.68) } else if (name === "next") { tri(s*.1, s*.34, 1); tri(s*.5, s*.34, 1) } else { tri(s*.16, s*.34, -1); tri(s*.56, s*.34, -1) } } }
