import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

// A pane of glass lying on the wallpaper: clear in the middle, bending the
// picture more and more towards the rim. Same look as native/glass draws for bars.
Item {
    id: pane

    property real corner
    property color base
    property Item paper
    property real milkiness
    property rect spot // where we are on the wallpaper

    function place() {
        var a = pane.mapToItem(paper, 0, 0);
        spot = Qt.rect(a.x / paper.width, a.y / paper.height, pane.width / paper.width, pane.height / paper.height);
    }

    Component.onCompleted: place()
    onWidthChanged: place()
    onHeightChanged: place()

    Timer { // follows the widget while it is being dragged
        interval: PlasmaCore.Units.longDuration * 2
        repeat: true
        running: true
        onTriggered: pane.place()
    }

    ShaderEffectSource {
        id: shot

        // a small copy, stretched: that is the blur
        sourceItem: pane.paper
        textureSize: Qt.size(Math.round(pane.paper.width / 5), Math.round(pane.paper.height / 5))
        mipmap: true
        smooth: true
        visible: false
    }

    ShaderEffect {
        readonly property variant src: shot
        readonly property vector4d spot: Qt.vector4d(pane.spot.x, pane.spot.y, pane.spot.width, pane.spot.height)
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real corner: pane.corner
        readonly property real milk: 0.16 + 0.78 * pane.milkiness
        readonly property vector3d base: Qt.vector3d(pane.base.r, pane.base.g, pane.base.b)

        anchors.fill: parent
        blending: true
        fragmentShader: "
            varying highp vec2 qt_TexCoord0;
            uniform lowp float qt_Opacity;
            uniform sampler2D src;
            uniform highp vec4 spot;
            uniform highp vec2 size;
            uniform highp float corner;
            uniform highp float milk;
            uniform highp vec3 base;
            highp float sdf(highp vec2 p, highp vec2 h) {
                highp vec2 q = abs(p) - h + corner;
                return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
            }
            highp vec3 back(highp vec2 p) {
                highp vec2 u = clamp(spot.xy + p / size * spot.zw, 0.002, 0.998);
                highp vec2 s = spot.zw / size * 3.0;
                return (texture2D(src, u).rgb * 2.0 + texture2D(src, u + s).rgb + texture2D(src, u - s).rgb
                    + texture2D(src, u + vec2(s.x, -s.y)).rgb + texture2D(src, u + vec2(-s.x, s.y)).rgb) / 6.0;
            }
            void main() {
                highp vec2 px = qt_TexCoord0 * size, h = size * 0.5, p = px - h, e = vec2(1.0, 0.0);
                highp float d = sdf(p, h);
                highp vec2 n = normalize(vec2(sdf(p + e.xy, h) - sdf(p - e.xy, h), sdf(p + e.yx, h) - sdf(p - e.yx, h)) + 1e-5);
                highp float t = clamp(1.0 + d / 30.0, 0.0, 1.0);
                highp float bend = (1.0 - sqrt(max(1.0 - t * t, 0.0))) * 60.0;
                highp vec3 c = vec3(back(px - n * bend * 1.12).r, back(px - n * bend).g, back(px - n * bend * 0.88).b);
                c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.45);
                c = mix(c, base, milk * (1.0 - 0.45 * t));
                c += 0.10 * smoothstep(0.5, 0.0, px.y / size.y) * (1.0 - 0.6 * t);
                highp float s = dot(n, normalize(vec2(-0.55, -0.85)));
                highp float hit = pow(max(s, 0.0), 1.6) + 0.75 * pow(max(-s, 0.0), 2.4);
                highp float rim = smoothstep(-2.0, -0.6, d) * smoothstep(0.5, -0.4, d);
                highp float halo = smoothstep(-9.0, -1.0, d) * smoothstep(0.5, -0.5, d);
                c += rim * (0.8 * hit + 0.14) + halo * 0.16 * hit - (1.0 - hit) * halo * 0.07;
                highp float a = clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
                gl_FragColor = vec4(min(c, 1.0) * a, a);
            }"
    }
}
