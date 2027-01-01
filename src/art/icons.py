#!/usr/bin/env python3
"""Tern OS icon theme generator. Everything here is original artwork, limited to
the SVG features QtSvg can draw (gradients + opacity, no filters/clips)."""

import colorsys
import os, math, sys, shutil

OUT = sys.argv[1]
W = '#ffffff'


def squircle(cx, cy, r, n=5.0, steps=72):
    p = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        p.append((cx + math.copysign(abs(c) ** (2 / n), c) * r, cy + math.copysign(abs(s) ** (2 / n), s) * r))
    d = 'M%.2f %.2f' % p[0]
    k = len(p)
    for i in range(k):
        p0, p1, p2, p3 = p[i - 1], p[i], p[(i + 1) % k], p[(i + 2) % k]
        d += 'C%.2f %.2f %.2f %.2f %.2f %.2f' % (
            p1[0] + (p2[0] - p0[0]) / 6,
            p1[1] + (p2[1] - p0[1]) / 6,
            p2[0] - (p3[0] - p1[0]) / 6,
            p2[1] - (p3[1] - p1[1]) / 6,
            *p2,
        )
    return d + 'Z'


SQ = squircle(64, 63, 55)
SQi = squircle(64, 63, 54.2)
SQin = squircle(64, 63, 52.4)
SH = squircle(64, 65.5, 55.5)
SH2 = squircle(64, 64.5, 55.8)


def grad(id, a, b, x1=0, y1=0, x2=0, y2=1, mid=None):
    m = f'<stop offset=".5" stop-color="{mid}"/>' if mid else ''
    return f'<linearGradient id="{id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{a}"/>{m}<stop offset="1" stop-color="{b}"/></linearGradient>'


def blend(a, b, t):
    pick = lambda h: [int(h[i : i + 2], 16) for i in (1, 3, 5)]
    return '#%02x%02x%02x' % tuple(
        round(x + (y - x) * t) for x, y in zip(pick(a.ljust(7, a[-1])), pick(b.ljust(7, b[-1])))
    )


def vivid(h, sat=1.55, light=1.0):
    """Candy colours: push a pigment towards full strength, leave greys alone."""
    r, g, b = (int(h[i : i + 2], 16) / 255 for i in (1, 3, 5))
    hue, l, s = colorsys.rgb_to_hls(r, g, b)
    if max(r, g, b) - min(r, g, b) > 0.09:
        s = min(0.95, s * sat)
    return '#%02x%02x%02x' % tuple(round(x * 255) for x in colorsys.hls_to_rgb(hue, min(1, l * light), s))


def sheen(cx, cy, r, top, bottom, n=5.0):
    """The bright cap of glass that sits over the upper half of every icon."""
    edge = []
    for i in range(61):
        t = math.pi + math.pi * i / 60
        c, s = math.cos(t), math.sin(t)
        x = cx + math.copysign(abs(c) ** (2 / n), c) * r
        y = cy + math.copysign(abs(s) ** (2 / n), s) * r
        edge.append((x, min(y, bottom)))
    d = 'M%.1f %.1f' % edge[0] + ''.join('L%.1f %.1f' % p for p in edge[1:])
    return d + f'Q{cx} {top:.1f} {edge[0][0]:.1f} {edge[0][1]:.1f}Z'


CAP = sheen(64, 62, 50.5, 76, 58)
GLASS = (
    '<linearGradient id="gc" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="{0}"/>'
    '<stop offset="1" stop-color="#fff" stop-opacity="{1}"/></linearGradient>'
    '<radialGradient id="gl" cx=".5" cy="1.02" r=".72"><stop offset="0" stop-color="#fff" stop-opacity="{2}"/>'
    '<stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>'
)


def app(a, b, glyph, extra='', mid=None, light=False, shadow=True):
    """A glass tile: saturated body, glow from below, the symbol, then the cap of light."""
    if not light:
        a, b = vivid(a, light=0.98), vivid(b, light=0.86)
    rim = '#9aa7b0' if light else vivid(b, 1.2, 0.62)
    glass = GLASS.format(0.6, 0.06, 0.4) if light else GLASS.format(0.78, 0.14, 0.55)
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>'
        f'{grad("b", a, b, 0, 0, 0, 1, mid)}{glass}{extra}</defs>'
        f'<path d="{SH}" fill="#000" fill-opacity=".16"/><path d="{SH2}" fill="#000" fill-opacity=".18"/>'
        f'<path d="{SQ}" fill="url(#b)"/><path d="{SQ}" fill="url(#gl)"/>{glyph}'
        f'<path d="{CAP}" fill="url(#gc)"/><path d="{SQi}" fill="none" stroke="{rim}" stroke-width="2"/>'
        f'<path d="{SQin}" fill="none" stroke="#fff" stroke-opacity=".35" stroke-width="1.2"/></svg>'
    )


def dual(g, dy=2.2, op=0.16):
    """soft offset shadow: same glyph in black behind"""
    import re

    s = re.sub(r'(fill|stroke)="(?!none)[^"]*"', r'\1="#000"', g)
    s = re.sub(r'(fill|stroke)-opacity="[^"]*"', '', s)
    s = re.sub(r' opacity="[^"]*"', '', s)
    return f'<g transform="translate(0 {dy})" opacity="{op}">{s}</g>{g}'


def rr(x, y, w, h, r, f=W, o=''):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" {o}/>'


def ci(x, y, r, f=W, o=''):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" {o}/>'


def pa(d, f=W, o=''):
    return f'<path d="{d}" fill="{f}" {o}/>'


def st(d, c=W, w=7, o=''):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {o}/>'


def ring(x, y, r, c=W, w=7, o=''):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{c}" stroke-width="{w}" {o}/>'


def ln(x1, y1, x2, y2, c=W, w=5, o=''):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{c}" stroke-width="{w}" stroke-linecap="round" {o}/>'


def gear(cx, cy, ro, ri, n, hole):
    d = ''
    for i in range(n):
        a = 2 * math.pi * i / n
        w = math.pi / n
        for k, (r, t) in enumerate([(ri, -w * 0.98), (ro, -w * 0.55), (ro, w * 0.55), (ri, w * 0.98)]):
            d += ('M' if not d else 'L') + '%.2f %.2f' % (cx + r * math.cos(a + t), cy + r * math.sin(a + t))
    d += 'Z'
    return d, f'M{cx-hole} {cy}a{hole} {hole} 0 1 0 {2*hole} 0a{hole} {hole} 0 1 0 {-2*hole} 0Z'


# ---- logo: a tern in flight, drawn as a set of three blades
# Three flat shapes and a beak. "light" is for dark backgrounds.
BIRD = [
    'M60 78 C40 62 22 34 14 12 C44 20 66 40 72 66 C73 74 67 82 60 78Z',
    'M60 78 C62 50 84 28 118 20 C108 48 92 68 72 80 C67 83 60 84 60 78Z',
    'M26 96 C44 80 74 64 101 75 L101 82 C88 86 76 99 58 104 C44 106 34 102 26 96Z',
]
BEAK = 'M100 74.500 L121 81.500 C113 82.500 106 82.500 100 83.500Z'
INK = dict(
    dark=('#2f6b7d', '#7fb0b8', '#17475a', '#c6452f'), light=('#7fb0b8', '#4d8c9b', '#eef3f2', '#e0614a')
)


def logo(ox=0, oy=0, s=1, mono=None, tone='dark'):
    c = (mono,) * 4 if mono else INK[tone]
    op = (0.8, 0.55, 1, 1) if mono else (1,) * 4
    g = ''.join(f'<path d="{d}" fill="{f}" fill-opacity="{o}"/>' for d, f, o in zip(BIRD + [BEAK], c, op))
    return f'<g transform="translate({64+ox} {64+oy}) scale({s}) translate(-66 -59)">{g}</g>'


A = {}


def add(names, svg):
    for n in names.split():
        A[n] = svg


add(
    'tern-files system-file-manager org.kde.dolphin dolphin folder-app',
    app(
        '#6db3d6',
        '#419cc9',
        dual(
            pa('M30 44q0-7 7-7h17q4 0 6 3l4 5h27q7 0 7 7v6H30z', '#e9f2f5')
            + pa('M27 57q0-4 4-4h66q4 0 4 4l-3 29q-1 7-8 7H38q-7 0-8-7z', W)
        )
        + rr(50, 74, 28, 6, 3, '#54a6cf', 'fill-opacity=".85"'),
    ),
)
add(
    'utilities-terminal org.kde.konsole konsole terminal',
    app('#424e51', '#101619', dual(st('M36 46l18 16-18 16', '#6cc1bc', 8) + ln(62, 82, 90, 82, W, 8))),
)
add(
    'preferences-system systemsettings tern-settings preferences-desktop org.kde.systemsettings',
    app(
        '#b0bcc0',
        '#627175',
        dual(
            ln(34, 44, 94, 44, W, 7, 'stroke-opacity=".55"')
            + ln(34, 64, 94, 64, W, 7, 'stroke-opacity=".55"')
            + ln(34, 84, 94, 84, W, 7, 'stroke-opacity=".55"')
            + ci(76, 44, 10.5)
            + ci(48, 64, 10.5)
            + ci(82, 84, 10.5)
        )
        + ci(76, 44, 4.5, '#738287')
        + ci(48, 64, 4.5, '#738287')
        + ci(82, 84, 4.5, '#738287'),
    ),
)
add(
    'plasmadiscover tern-store org.kde.discover system-software-install software-store',
    app(
        '#72b1d3',
        '#b15772',
        dual(
            st('M48 50v-5a16 16 0 0 1 32 0v5', W, 6)
            + pa('M34 52q0-4 4-4h52q4 0 4 4l3 36q0 7-7 7H38q-7 0-7-7z')
        )
        + pa(
            'M64 60v18M55 71l9 9 9-9',
            'none',
            'stroke="#5da0c4" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round"',
        ),
    ),
)
add(
    'gwenview org.kde.gwenview multimedia-photo-viewer photos',
    app(
        '#86c0dd',
        '#54a6cf',
        dual(rr(26, 34, 76, 60, 11))
        + rr(32, 40, 64, 48, 6, '#b5d8ea')
        + ci(78, 53, 7, '#e1a134')
        + pa('M32 82l20-22 14 14 8-7 22 21q0 0-4 0H38q-6 0-6-6z', '#4b8682')
        + pa('M52 60l14 14-14 14H38q-6 0-6-6z', '#376d69'),
    ),
)
add(
    'vlc org.videolan.VLC multimedia-video-player video',
    app(
        '#e3aa46',
        '#d45039',
        dual(ci(64, 63, 32, W))
        + pa('M56 47.5q0-4 3.5-2l21 14.5q3 2.5 0 5l-21 14.5q-3.5 2-3.5-2z', '#d4543d'),
    ),
)
add(
    'elisa org.kde.elisa multimedia-audio-player music',
    app(
        '#e49182',
        '#c8523d',
        dual(pa('M52 42q0-3 3-4l30-7q4-1 4 3v42a11 9.5 0 1 1-7-8.8V49l-23 5v33a11 9.5 0 1 1-7-8.8z')),
    ),
)
add(
    'kcalc accessories-calculator org.kde.kcalc calculator',
    app(
        '#505b5e',
        '#1f2529',
        rr(34, 30, 60, 18, 6, '#bddfcf')
        + rr(74, 36, 14, 6, 3, '#406a57')
        + ''.join(
            rr(
                34 + c * 21.5,
                55 + r * 14.6,
                17,
                10.6,
                5,
                '#e2a53c' if c == 2 else '#f0f4f5',
                'fill-opacity="%s"' % (1 if c == 2 else 0.9),
            )
            for r in range(3)
            for c in range(3)
        ),
    ),
)
add(
    'kate org.kde.kate accessories-text-editor kwrite org.kde.kwrite text-editor',
    app(
        '#f9fbfc',
        '#e9decc',
        rr(14, 24, 0, 0, 0)
        + ''.join(ln(32, y, x, y, '#9babb0', 4.5) for y, x in ((42, 82), (54, 92), (66, 76), (78, 60)))
        + dual(
            f'<g transform="rotate(42 84 72)">{rr(77,34,14,46,2,"#e2a53c")}{rr(77,30,14,9,4,"#e18777")}{pa("M77 80h14l-7 14z","#f4dcb4")}{pa("M81.5 89h5l-2.5 5z","#404e53")}</g>'
        ),
        light=True,
    ),
)
add(
    'okular org.kde.okular document-viewer pdf-viewer',
    app(
        '#e08474',
        '#ad4d3d',
        dual(rr(38, 28, 52, 70, 7))
        + rr(46, 38, 36, 5, 2.5, '#ce6856')
        + ''.join(rr(46, 50 + i * 10, w, 4, 2, '#dce1e3') for i, w in enumerate((36, 30, 36, 22)))
        + rr(46, 84, 16, 7, 3.5, '#f2c9c2'),
    ),
)
add(
    'ark org.kde.ark archive-manager utilities-file-archiver',
    app(
        '#e9bc6e',
        '#ca902b',
        dual(rr(32, 38, 64, 54, 9, '#f4f1e9'))
        + rr(32, 38, 64, 16, 8, '#f1d39f')
        + ''.join(rr(60 if i % 2 else 64, 36 + i * 6.4, 5, 4.6, 1.4, '#8b6015') for i in range(5))
        + rr(57, 70, 15, 18, 5, '#8b6015')
        + rr(61.5, 77, 6, 7, 3, '#f4f1e9'),
    ),
)
add(
    'spectacle org.kde.spectacle applets-screenshooter screenshot',
    app(
        '#67b2ad',
        '#2e6b67',
        dual(
            st('M36 50V42q0-6 6-6h8M78 36h8q6 0 6 6v8M92 76v8q0 6-6 6h-8M50 90h-8q-6 0-6-6v-8', W, 6.5)
            + ring(64, 63, 13, W, 6.5)
        )
        + ci(64, 63, 4.5),
    ),
)
add(
    'kolourpaint org.kde.kolourpaint paint applications-graphics',
    app(
        '#fff',
        '#ecf1f3',
        dual(
            pa(
                'M64 30c-20 0-35 14-35 33s14 32 31 32c7 0 9-4 8-9-1-6 2-9 8-9h9c8 0 14-6 14-15 0-19-15-32-35-32z',
                '#e5cfa9',
            )
        )
        + ci(48, 54, 6, '#de7967')
        + ci(63, 45, 6, '#e1a134')
        + ci(79, 51, 6, '#508f72')
        + ci(44, 70, 6, '#56a7cf')
        + ci(56, 81, 5, '#bf778c'),
        light=True,
    ),
)
add(
    'kamoso org.kde.kamoso camera-web camera-photo camera tern-camera',
    app(
        '#707c80',
        '#2b3436',
        dual(rr(28, 42, 72, 48, 12) + pa('M48 43l5-8q1-2 4-2h14q3 0 4 2l5 8z'))
        + ci(64, 66, 17, '#2f3a3d')
        + ci(64, 66, 12, '#61add3')
        + ci(64, 66, 6.5, '#1c2930')
        + ci(59.5, 61, 3, W, 'fill-opacity=".85"')
        + ci(90, 52, 3, '#de7967'),
    ),
)
add(
    'keepassxc org.keepassxc.KeePassXC passwords dialog-password',
    app('#65ae8c', '#28625e', dual(ring(51, 55, 14, W, 9) + st('M61.5 65.5l25 25M78 82l8-8', W, 9))),
)
add(
    'thunderbird-alt mail internet-mail',
    app(
        '#7bbada',
        '#3a98c7',
        dual(rr(27, 40, 74, 48, 9))
        + pa(
            'M31 46l28 23q5 4 10 0l28-23',
            'none',
            'stroke="#60acd2" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"',
        ),
    ),
)
add(
    'filelight org.kde.filelight disk-usage',
    app(
        '#ffffff',
        '#e9f0f2',
        ''.join(
            f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}"/>'
            for d, c, w in (
                ('M64 33a30 30 0 0 1 30 30', '#dd7764', 13),
                ('M94 63a30 30 0 0 1-45 26', '#e1a134', 13),
                ('M49 89a30 30 0 0 1-15-26', '#508f72', 13),
                ('M34 63a30 30 0 0 1 30-30', '#56a7cf', 13),
            )
        )
        + ci(64, 63, 15, '#62a3c5'),
        light=True,
    ),
)
add(
    'partitionmanager org.kde.partitionmanager drive-manager',
    app(
        '#96a7ac',
        '#4e5e63',
        dual(rr(30, 34, 68, 58, 11))
        + rr(38, 42, 52, 9, 4.5, '#e6ecee')
        + rr(38, 42, 30, 9, 4.5, '#56a7cf')
        + rr(38, 57, 52, 9, 4.5, '#e6ecee')
        + rr(38, 57, 16, 9, 4.5, '#508f72')
        + rr(38, 72, 52, 9, 4.5, '#e6ecee')
        + rr(38, 72, 41, 9, 4.5, '#e2a53c'),
    ),
)
add(
    'kdeconnect org.kde.kdeconnect.app phone-link phone',
    app(
        '#84bfdc',
        '#5c9dc0',
        dual(rr(46, 28, 36, 70, 9))
        + rr(51, 37, 26, 46, 3, '#65a3c5')
        + rr(58, 89, 12, 4, 2, '#b2c5cf')
        + st('M57 60l5 5 10-11', W, 5),
    ),
)
add(
    'timeshift backup',
    app(
        '#70b495',
        '#2f6d69',
        dual(
            st('M40 50a28 28 0 1 1-4 15', W, 7.5) + st('M37 35v16h16', W, 7.5) + st('M64 48v17l11 7', W, 6.5)
        ),
    ),
)
add(
    'simplescreenrecorder screen-recorder',
    app('#e38e7f', '#9f4839', dual(rr(28, 36, 72, 46, 9) + rr(52, 86, 24, 6, 3)) + ci(64, 59, 12, '#c85f4d')),
)
add(
    'qbittorrent org.qbittorrent.qBittorrent downloads-app',
    app(
        '#75b7d8',
        '#4281a1',
        dual(st('M64 34v36M48 57l16 16 16-16', W, 8) + st('M36 78v6q0 7 7 7h42q7 0 7-7v-6', W, 8)),
    ),
)
add(
    'ksystemlog utilities-log-viewer logs',
    app(
        '#fff',
        '#e9eff1',
        ''.join(
            ci(38, y, 4, c) + rr(48, y - 3, w, 6, 3, '#bcc8cc')
            for y, c, w in (
                (40, '#508f72', 42),
                (55, '#e2a53c', 30),
                (70, '#508f72', 46),
                (85, '#de7967', 24),
            )
        ),
        light=True,
    ),
)
add(
    'kfind org.kde.kfind system-search search',
    app('#89bdda', '#4f86a4', dual(ring(58, 57, 20, W, 8) + ln(74, 73, 92, 91, W, 10))),
)
add(
    'skanlite scanner org.kde.skanlite',
    app(
        '#9abdce',
        '#4e6875',
        dual(rr(28, 58, 72, 30, 8) + pa('M34 54l54-22q4-1 5 2l1 3L48 56z', '#cedfe8'))
        + rr(36, 68, 56, 5, 2.5, '#6db392')
        + ci(90, 81, 3, '#6db392'),
    ),
)
add(
    'kclock org.kde.kclock clock preferences-system-time',
    app(
        '#364144',
        '#131a1c',
        dual(ci(64, 63, 36))
        + ''.join(
            ln(
                64 + 29 * math.sin(i * math.pi / 6),
                63 - 29 * math.cos(i * math.pi / 6),
                64 + 31.5 * math.sin(i * math.pi / 6),
                63 - 31.5 * math.cos(i * math.pi / 6),
                '#919da1' if i % 3 else '#1f2529',
                3,
            )
            for i in range(12)
        )
        + ln(64, 63, 64, 43, '#1f2529', 5)
        + ln(64, 63, 78, 70, '#1f2529', 5)
        + ln(64, 63, 50, 80, '#d86450', 2.4)
        + ci(64, 63, 3.8, '#d86450'),
    ),
)
add(
    'utilities-system-monitor org.kde.plasma-systemmonitor system-monitor ksysguard',
    app(
        '#243138',
        '#0d1317',
        ln(28, 46, 100, 46, '#ffffff', 1.5, 'stroke-opacity=".12"')
        + ln(28, 64, 100, 64, '#ffffff', 1.5, 'stroke-opacity=".12"')
        + ln(28, 82, 100, 82, '#ffffff', 1.5, 'stroke-opacity=".12"')
        + pa('M28 74l13-4 10-20 12 30 12-38 10 26 15-6v33H28z', '#56b9b2', 'fill-opacity=".18"')
        + st('M28 74l13-4 10-20 12 30 12-38 10 26 15-6', '#56b9b2', 5),
    ),
)
add(
    'libreoffice-startcenter libreoffice-main office',
    app(
        '#879ba4',
        '#44555d',
        dual(
            rr(34, 32, 26, 28, 6)
            + rr(68, 32, 26, 28, 6, W, 'fill-opacity=".75"')
            + rr(34, 66, 26, 28, 6, W, 'fill-opacity=".75"')
            + rr(68, 66, 26, 28, 6)
        ),
    ),
)
add(
    'libreoffice-writer word-processor',
    app(
        '#76b8d8',
        '#3b7fa2',
        dual(rr(36, 28, 56, 70, 7))
        + rr(45, 39, 24, 6, 3, '#4797bf')
        + ''.join(rr(45, 52 + i * 10, w, 4.6, 2.3, '#a5cadc') for i, w in enumerate((38, 38, 32, 38))),
    ),
)
add(
    'libreoffice-calc spreadsheet',
    app(
        '#73b294',
        '#2a6047',
        dual(rr(30, 34, 68, 58, 7))
        + rr(30, 34, 68, 13, 6, '#bddacc')
        + ''.join(ln(x, 36, x, 90, '#69a287', 2.6) for x in (52, 75))
        + ''.join(ln(32, y, 96, y, '#69a287', 2.6) for y in (47, 62, 77))
        + rr(53.5, 63.5, 20, 12, 0, '#3a7459'),
    ),
)
add(
    'libreoffice-impress presentation',
    app(
        '#e9bb6b',
        '#b14d3b',
        dual(rr(28, 34, 72, 46, 7) + st('M64 80v8M52 94l12-8 12 8', W, 5.5))
        + rr(38, 58, 9, 13, 2.5, '#efcf97')
        + rr(51, 50, 9, 21, 2.5, '#dc7361')
        + rr(64, 43, 9, 28, 2.5, '#c14f3b')
        + ci(85, 50, 6, '#efcf97'),
    ),
)
add(
    'libreoffice-draw drawing',
    app('#ebc27b', '#bc811c', dual(ci(52, 54, 18) + rr(56, 56, 36, 34, 6, '#f6e2c1'))),
)
add(
    'libreoffice-math',
    app(
        '#dba7b7',
        '#a25c71',
        dual(st('M36 66l8-3 9 22 13-46h26', W, 7)) + st('M72 62l16 18M88 62l-16 18', W, 6),
    ),
)
add(
    'tern-toolbox applications-utilities toolbox',
    app(
        '#e38e7f',
        '#bf5c4a',
        dual(st('M50 48v-6q0-6 6-6h16q6 0 6 6v6', W, 6.5) + rr(28, 47, 72, 44, 9))
        + rr(28, 64, 72, 5, 0, '#d28172')
        + rr(57, 59, 14, 15, 4, '#d28172')
        + rr(61, 63, 6, 7, 2, W),
    ),
)
add(
    'tern-run application-x-executable-app',
    app(
        '#69acd0',
        '#3e91bb',
        dual(
            rr(30, 30, 30, 30, 9, W)
            + rr(68, 30, 30, 30, 9, W, 'fill-opacity=".72"')
            + rr(30, 68, 30, 30, 9, W, 'fill-opacity=".72"')
        )
        + dual(pa('M74 72q0-4 3.6-2l19 11.5q3 2 0 4l-19 11.5q-3.600 2-3.600-2z')),
        mid='#61acd2',
    ),
)
add('tern-welcome tern-logo-app start-here-app', app('#ffffff', '#edf3f4', logo(0, 0, 0.78), light=True))
add(
    'tern-install calamares system-os-installer',
    app('#68abcf', '#233139', logo(0, -13, 0.56, W) + dual(st('M64 70v22M54 83l10 10 10-10', W, 6.5))),
)
add(
    'wine wine-winecfg windows-apps winecfg',
    app(
        '#72b5d7',
        '#4684a4',
        dual(rr(28, 34, 72, 56, 9))
        + rr(28, 34, 72, 14, 7, '#c0deed')
        + ci(37, 41, 2.6, '#78b3d1')
        + ci(45, 41, 2.600, '#78b3d1')
        + rr(38, 56, 24, 24, 5, '#54a1c8')
        + rr(68, 56, 22, 5, 2.5, '#b8d5e3')
        + rr(68, 66, 22, 5, 2.5, '#b8d5e3')
        + rr(68, 75, 14, 5, 2.5, '#b8d5e3'),
    ),
)
add(
    'winetricks wine-uninstaller',
    app(
        '#89bdda',
        '#4d7e98',
        dual(
            ln(40, 88, 74, 54, W, 9)
            + pa('M82 28l4 11 11 4-11 4-4 11-4-11-11-4 11-4z')
            + pa('M52 34l2.500 7 7 2.500-7 2.500-2.500 7-2.500-7-7-2.500 7-2.500z')
        ),
    ),
)
add(
    'tern-widgets preferences-desktop-plasma widgets',
    app(
        '#e9bc6e',
        '#de7c6b',
        dual(rr(30, 30, 30, 30, 10) + rr(68, 30, 30, 30, 10, W, 'fill-opacity=".8"') + rr(30, 68, 68, 28, 10))
        + ci(45, 45, 6.5, '#de7a68')
        + st('M74 50l6-8 5 5 6-9', '#e28979', 3.6)
        + rr(39, 77, 28, 4, 2, '#eaaca1')
        + rr(39, 85, 18, 4, 2, '#f1c5be'),
    ),
)
add(
    'tern-users system-users preferences-desktop-user user-family',
    app(
        '#86c0dd',
        '#589dc2',
        dual(
            ci(47, 51, 11, W, 'fill-opacity=".78"')
            + pa('M27 88q0-20 20-20 6 0 10 2-10 6-11 18z', W, 'fill-opacity=".78"')
            + ci(74, 49, 14)
            + pa('M49 92q0-25 25-25t25 25q0 2-2 2H51q-2 0-2-2z')
        ),
    ),
)
add(
    'preferences-desktop-display-app video-display-app tern-display',
    app(
        '#73b6d7',
        '#4693b9',
        dual(rr(26, 34, 76, 46, 8) + rr(50, 86, 28, 6, 3)) + rr(32, 40, 64, 34, 4, '#63a8cb'),
    ),
)
add(
    'tern-performance speedometer',
    app(
        '#e6b156',
        '#cb5e4b',
        dual(st('M36 82a32 32 0 1 1 56 0', W, 8) + ln(64, 68, 80, 48, W, 6) + ci(64, 68, 6.5)),
    ),
)
add(
    'tern-network preferences-system-network',
    app('#6fb4d6', '#4093bc', dual(st('M32 55q32-28 64 0M43 68q21-18 42 0', W, 8) + ci(64, 82, 7))),
)
add(
    'tern-bluetooth preferences-system-bluetooth',
    app('#6db3d6', '#437e9d', dual(st('M47 48l34 31-17 16V31l17 16-34 31', W, 6.5))),
)
add(
    'tern-sound preferences-desktop-sound',
    app(
        '#e08474',
        '#c85844',
        dual(
            pa('M32 54q0-3 3-3h11l17-13q4-3 4 2v46q0 5-4 2L46 75H35q-3 0-3-3z')
            + st('M77 52q8 11 0 22M87 43q15 20 0 40', W, 6)
        ),
    ),
)
add(
    'tern-power preferences-system-power-management',
    app(
        '#7abd9e',
        '#3d755b',
        dual(
            rr(26, 46, 66, 34, 10, 'none', 'stroke="#fff" stroke-width="6"')
            + rr(95, 56, 6, 14, 3)
            + rr(33, 53, 38, 20, 5)
        ),
    ),
)
add(
    'tern-keyboard preferences-desktop-keyboard input-keyboard-app',
    app(
        '#c6d0d3',
        '#79888c',
        dual(rr(24, 42, 80, 44, 9))
        + ''.join(rr(31 + c * 11.4, 49 + r * 10.4, 8, 7, 2.2, '#92a0a4') for r in range(2) for c in range(6))
        + rr(42, 70.500, 44, 7, 2.500, '#92a0a4'),
    ),
)
add(
    'tern-mouse preferences-desktop-mouse',
    app('#d4dcde', '#869499', dual(rr(44, 30, 40, 66, 20)) + rr(61, 41, 6, 14, 3, '#869499')),
)
add(
    'tern-printer preferences-devices-printer system-config-printer printer-app',
    app(
        '#8bc3de',
        '#56829a',
        dual(rr(42, 30, 44, 22, 4, '#e9f2f5') + rr(28, 48, 72, 32, 9))
        + rr(42, 66, 44, 30, 4, '#f4f8f9')
        + rr(49, 75, 30, 4, 2, '#8fb2c6')
        + rr(49, 84, 20, 4, 2, '#8fb2c6')
        + ci(90, 57, 3, '#508f72'),
    ),
)
add(
    'tern-firewall security-high-app preferences-security-firewall firewall-config',
    app(
        '#e8b762',
        '#b35747',
        dual(pa('M64 28l30 10v24q0 24-30 37-30-13-30-37V38z')) + st('M51 63l9 9 18-19', '#c15643', 7),
    ),
)
add(
    'tern-updates system-software-update',
    app(
        '#6db4b0',
        '#377695',
        dual(
            st('M38 56a28 28 0 0 1 50-8M90 72a28 28 0 0 1-50 8', W, 7.5)
            + st('M90 33v16H74M38 95V79h16', W, 7.5)
        ),
    ),
)
add(
    'tern-apps preferences-desktop-default-applications applications-all',
    app(
        '#8cbfdb',
        '#528fb0',
        dual(
            ''.join(
                ci(42 + c * 22, 41 + r * 22, 7.5, W, 'fill-opacity="%s"' % (1 if (r + c) % 2 == 0 else 0.75))
                for r in range(3)
                for c in range(3)
            )
        ),
    ),
)
add(
    'tern-about help-about-app hwinfo org.kde.kinfocenter',
    app('#86c0dd', '#55a0c5', dual(ci(64, 42, 6.5) + rr(58, 55, 12, 38, 6))),
)
add(
    'tern-help help-browser system-help khelpcenter',
    app('#eaaa9f', '#b5637b', dual(st('M50 50a14 14 0 1 1 20 13q-6 3-6 10', W, 8) + ci(64, 88, 5.500))),
)
add('deja-dup org.gnome.DejaDup tern-backup', app('#7fb8a0', '#2f6e62', dual(
    rr(28, 62, 72, 30, 8) + st('M64 28v24M53 42l11 11 11-11', W, 7.5)) + rr(37, 74, 34, 6, 3, '#4d8f80') + ci(89, 77, 4, '#4d8f80')))
add('org.gnome.DiskUtility gnome-disks', app('#8fa3a8', '#4b5d63', dual(rr(28, 36, 72, 54, 9))
    + st('M36 64h12l6-14 10 26 7-18 4 6h17', '#3f8a86', 5)))
add('krdc org.kde.krdc', app('#7fb4cf', '#2f6b7d', dual(rr(26, 34, 76, 46, 8) + rr(50, 86, 28, 6, 3))
    + st('M48 47l11 10-11 10', '#2f6b7d', 6) + ln(66, 67, 80, 67, '#2f6b7d', 6)))
add('krfb org.kde.krfb', app('#e6a88f', '#b9543f', dual(rr(26, 34, 76, 46, 8) + rr(50, 86, 28, 6, 3))
    + ci(64, 52, 6.5, '#c6614b') + pa('M50 73q0-13 14-13t14 13z', '#c6614b')))
add('kmag org.kde.kmag magnifier', app('#f0cf8e', '#b9852c', dual(ring(57, 56, 21, W, 8) + ln(73, 72, 92, 91, W, 10) + st('M57 47v18M48 56h18', W, 5.5))))
add('orca', app('#8ab4a8', '#33695f', dual(ci(50, 46, 11) + pa('M30 88q0-24 20-24t20 24q0 2-2 2H32q-2 0-2-2z') + st('M78 50q7 11 0 22M88 42q13 19 0 38', W, 6))))
add('onboard', app('#9fb0b5', '#566a70', dual(rr(24, 40, 80, 46, 9)) + ''.join(rr(32 + c * 11, 48 + r * 11, 7.5, 7.5, 2, '#7d9096') for r in range(2) for c in range(6))
    + rr(46, 71, 36, 7.5, 2.5, '#c6614b')))
add(
    'tern-notes knotes notes',
    app(
        '#f5e0bc',
        '#ebc27b',
        rr(9.5, 24, 0, 0, 0)
        + ''.join(
            ln(34, y, x, y, '#a87d32', 4.500, 'stroke-opacity=".75"')
            for y, x in ((46, 94), (60, 88), (74, 94), (88, 66))
        ),
        light=True,
    ),
)
add(
    'tern-weather weather-app',
    app(
        '#7bbada',
        '#4b99c0',
        ci(80, 46, 15, '#e6b156')
        + dual(pa('M42 88a16 16 0 0 1-2-31.800 20 20 0 0 1 38-3 17.500 17.500 0 0 1 8 34.800z')),
    ),
)
add(
    'tern-calendar calendar office-calendar x-office-calendar',
    app(
        '#ffffff',
        '#eef2f4',
        pa('M14 47Q12 16 30 11.500 64 5.500 98 11.500 116 16 114 47z', '#dd7764')
        + ''.join(
            ci(38 + c * 17.300, 62 + r * 16, 4.400, '#dd7764' if (r, c) == (1, 2) else '#b0bbbf')
            for r in range(3)
            for c in range(4)
        ),
        light=True,
    ),
)
add(
    'tern-gamepad applications-games',
    app(
        '#7eb7d6',
        '#965065',
        dual(pa('M44 44h40q15 0 19 24 3 22-8 23-6 0-13-11H46q-7 11-13 11-11-1-8-23 4-24 19-24z'))
        + ln(47, 57, 47, 69, '#b3697f', 5)
        + ln(41, 63, 53, 63, '#b3697f', 5)
        + ci(78, 59, 4, '#e08474')
        + ci(86, 67, 4, '#55a1c7'),
    ),
)
add(
    'java openjdk-21 openjdk',
    app(
        '#ebc27b',
        '#b15444',
        dual(
            rr(36, 54, 46, 34, 10)
            + st('M82 60h5q8 0 8 8t-8 8h-5', W, 5.500)
            + st('M50 32q-5 6 0 13M64 30q-5 7 0 15', W, 5)
        ),
    ),
)
add(
    'tern-control control-center',
    app(
        '#7db7d6',
        '#4194be',
        dual(
            rr(28, 34, 72, 24, 12, 'none', 'stroke="#fff" stroke-width="6"')
            + ci(87, 46, 9)
            + rr(28, 68, 72, 24, 12, W, 'fill-opacity=".92"')
        )
        + ci(41, 80, 8, '#60acd2'),
    ),
)
add(
    'tern-chat tern-claude',
    app(
        '#f1c8c1',
        '#dca095',
        dual(pa('M34 38h60q9 0 9 9v29q0 9-9 9H66L50 99V85H34q-9 0-9-9V47q0-9 9-9z'))
        + ci(48, 62, 5, '#bd7164')
        + ci(64, 62, 5, '#bd7164')
        + ci(80, 62, 5, '#bd7164'),
    ),
)
add(
    'tern-maps maps',
    app(
        '#ecf0f2',
        '#e1e4e5',
        pa('M9.500 78Q30 66 52 80T118 70L117 86Q112 114 84 117.500H44Q12 116 10 88z', '#92c1d9')
        + st('M20 30L60 62 58 116M60 62L117 44', W, 9)
        + st('M20 30L60 62 58 116M60 62L117 44', '#e7b55e', 5)
        + dual(
            pa('M80 26a19 19 0 0 1 19 19c0 14-19 33-19 33S61 59 61 45a19 19 0 0 1 19-19z', '#db705d')
            + ci(80, 45, 7.5)
        ),
        light=True,
    ),
)
add(
    'tern-tv tv',
    app(
        '#73b1d3',
        '#4ca2cd',
        dual(st('M52 28l12 14 12-14', W, 5.500) + rr(28, 42, 72, 50, 11))
        + rr(35, 49, 58, 36, 6, '#303d43')
        + pa('M57 58q0-3 3-1.500l15 9q2.500 1.500 0 3l-15 9q-3 1.500-3-1.500z'),
    ),
)
add(
    'tern-recorder voice-memos',
    app(
        '#2f3739',
        '#0f1315',
        ''.join(
            rr(24 + i * 8.300, 63 - h / 2, 4.600, h, 2.300, '#de7967' if 3 < i < 7 else '#ffffff')
            for i, h in enumerate((10, 20, 34, 22, 44, 60, 40, 24, 32, 14))
        ),
    ),
)


add('tern-get', app('#4fb06a', '#17763a', dual(pa('M52 28h24v26h16L64 82 36 54h16z') + st('M34 78v8q0 8 8 8h44q8 0 8-8v-8', W, 8))))
card = lambda x, y, a, c, m: f'<g transform="rotate({a} {x+18} {y+26})">{rr(x, y, 37, 53, 5, W, 'stroke="#7c8a94" stroke-width="1.4"')}{pa(m, c, f'transform="translate({x+18.5} {y+27})"')}</g>'
HEART = 'M0 11C-16-1-11-12-5-12-2-12 0-9 0-7 0-9 2-12 5-12 11-12 16-1 0 11z'
SPADE = 'M0-13C14-2 12 7 6 7 3 7 1 5 1 4L4 12H-4L-1 4C-1 5-3 7-6 7-12 7-14-2 0-13z'
add('kpat org.kde.kpat', app('#5fae6a', '#1f7a3a', card(33, 34, -12, '#22282c', SPADE) + card(56, 36, 10, '#d0281f', HEART)))
add('kmines org.kde.kmines', app('#c4ccd1', '#7d8b94', dual(''.join(
    ln(64 + 22 * math.cos(i * math.pi / 4), 64 + 22 * math.sin(i * math.pi / 4), 64 + 33 * math.cos(i * math.pi / 4), 64 + 33 * math.sin(i * math.pi / 4), '#1d2327', 7)
    for i in range(8)) + ci(64, 64, 24, '#1d2327')) + ci(56, 56, 6, W, 'fill-opacity=".9"')))
add('kblocks org.kde.kblocks', app('#3d4a63', '#161d2c', ''.join(
    rr(30 + x * 17.5, 32 + y * 17.5, 15.5, 15.5, 2, c, 'stroke="#000" stroke-opacity=".35"') + rr(32 + x * 17.5, 34 + y * 17.5, 11.5, 4, 1, W, 'fill-opacity=".45"')
    for x, y, c in ((1, 0, '#e2a516'), (2, 0, '#e2a516'), (2, 1, '#e2a516'), (0, 2, '#c8342b'), (0, 3, '#c8342b'), (1, 3, '#c8342b'), (2, 3, '#2f8fd6'), (3, 3, '#2f8fd6'), (3, 2, '#2f8fd6')))))
add('pinball', app('#3a55a8', '#14204f', dual(ln(36, 92, 58, 100, '#e0352b', 9) + ln(92, 92, 70, 100, '#e0352b', 9)
    + ring(48, 50, 9, '#f2b632', 6) + ring(80, 50, 9, '#f2b632', 6) + ring(64, 72, 8, '#f2b632', 5)) + ci(64, 36, 8, '#dfe6ea') + ci(61, 33, 2.6)))
add('audacious', app('#56606a', '#20262c', dual(rr(26, 32, 76, 38, 4, '#0c1210'))
    + ''.join(rr(31 + i * 6.6, 65 - h, 5, h, 0, '#49e05a') + rr(31 + i * 6.6, 65 - h, 5, 2.4, 0, '#f0c030') for i, h in enumerate((8, 15, 24, 19, 27, 21, 13, 18, 10, 6)))
    + ''.join(rr(28 + i * 19, 78, 15.5, 13, 2, '#cfd6db') for i in range(4)) + pa('M33 81l7 3.5-7 3.5z', '#22282c') + rr(52, 81, 2.6, 7, 0, '#22282c') + rr(57, 81, 2.6, 7, 0, '#22282c')
    + rr(71, 81.5, 6.5, 6.5, 0, '#22282c') + pa('M90 81l5.500 3.500-5.500 3.500z', '#22282c')))
add('k3b org.kde.k3b', app('#f0a04a', '#c8442a', dual(ci(64, 62, 35, '#e6ecf0') + '') + pa('M64 62L94 44A35 35 0 0 1 99 62z', '#9fd0ea') + pa('M64 62L34 80A35 35 0 0 1 29 62z', '#b9e0c0')
    + ring(64, 62, 35, '#97a4ad', 1.5) + ci(64, 62, 11, W) + ring(64, 62, 11, '#97a4ad', 1.5) + ci(64, 62, 4.5, '#7c8a94')))
add('tern-saver preferences-desktop-screensaver', app('#2c5fa8', '#0d1f47', dual(rr(24, 32, 80, 50, 6, '#cdd6dc') + rr(52, 84, 24, 7, 2, '#cdd6dc')) + rr(30, 38, 68, 38, 2, '#070b14')
    + ''.join(ci(64 + d * math.cos(a), 57 + d * .62 * math.sin(a), r, W) for a, d, r in ((.4, 12, 1), (1.3, 20, 1.6), (2.2, 15, 1.2), (3, 26, 2), (4, 18, 1.4), (4.9, 9, .9), (5.6, 28, 2.1), (.9, 29, 1.9)))))
# ---- folders
def folder(em='', a='#6fb9e4', b='#3a8bcb', back='#3273ad'):
    """A plastic folder with a sheet of paper in it."""
    a, b, back = vivid(a, 1.4), vivid(b, 1.5, 0.95), vivid(back, 1.5, 0.9)
    front = 'M12 56q0-9 10-9h84q10 0 10 9v45q0 10-11 10H23q-11 0-11-10z'
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>'
        f'{grad("f", a, b)}{grad("k", back, vivid(back, 1, 1.15))}{GLASS.format(0.75, 0.12, 0.5)}</defs>'
        '<path d="M12 101q0 10 11 10h82q11 0 11-10V60H12z" fill="#000" fill-opacity=".2" transform="translate(0 3)"/>'
        f'<path d="M12 32q0-11 11-11h23q6 0 9 4l6 8h44q11 0 11 11v20H12z" fill="url(#k)" stroke="{vivid(back,1.2,.7)}" stroke-width="1.4"/>'
        '<rect x="20" y="39" width="88" height="40" rx="3" fill="#fff"/><path d="M26 43h60" stroke="#b9c6d0" stroke-width="1.6"/>'
        f'<path d="{front}" fill="url(#f)"/><path d="{front}" fill="url(#gl)"/>'
        f'<g transform="translate(64 81) scale(.5) translate(-64 -64)">{dual(em, 3, .3) if em else ""}</g>'
        '<path d="M15 57q0-7 8-7h82q8 0 8 7v14Q64 86 15 71z" fill="url(#gc)"/>'
        f'<path d="M12.8 56q0-8.200 9.200-8.200h84q9.200 0 9.200 8.200v45q0 9.200-10.200 9.200H23q-10.200 0-10.200-9.200z" fill="none" stroke="{vivid(b,1.2,.66)}" stroke-width="1.8"/></svg>'
    )



F = {}


def addf(n, s):
    for x in n.split():
        F[x] = s


S = lambda d, w=11: st(d, W, w)
addf('folder inode-directory folder-blue', folder())
addf('folder-open folder-drag-accept', folder())
addf('user-home folder-home', folder(S('M28 62l36-32 36 32M40 58v36h48V58'), '#86c0dd', '#4ca2cd'))
addf(
    'user-desktop folder-desktop',
    folder(
        rr(22, 30, 84, 54, 9, 'none', 'stroke="#fff" stroke-width="11"') + S('M48 102h32'),
        '#99c6df',
        '#5d9dc0',
        '#53859f',
    ),
)
addf('folder-documents folder-text', folder(S('M30 36h68M30 64h68M30 92h40')))
addf(
    'folder-download folder-downloads',
    folder(S('M64 24v54M40 56l24 24 24-24M30 102h68'), '#70b7b2', '#306f6b', '#265b58'),
)
addf(
    'folder-music folder-sound',
    folder(
        pa('M48 32l50-12v58a15 13 0 1 1-10-12.300V44L58 51v40a15 13 0 1 1-10-12.300z'),
        '#e9a59a',
        '#ca6351',
        '#a55244',
    ),
)
addf(
    'folder-pictures folder-image folder-images',
    folder(
        rr(20, 28, 88, 72, 12, 'none', 'stroke="#fff" stroke-width="10"')
        + ci(46, 52, 8)
        + S('M28 92l26-24 16 14 12-10 20 18', 9),
        '#ebc076',
        '#d7992f',
        '#b37f27',
    ),
)
addf(
    'folder-videos folder-video',
    folder(pa('M42 32q0-8 7-4l50 32q6 4 0 8L49 100q-7 4-7-4z'), '#daa4b4', '#b06078', '#8f5063'),
)
addf(
    'folder-publicshare folder-public folder-shared folder-network folder-remote',
    folder(
        ci(44, 46, 13)
        + ci(86, 50, 11)
        + pa('M20 98q0-32 24-32t24 32z')
        + pa('M74 98q1-18-6-26 6-5 16-5 22 0 24 31z'),
        '#87bca3',
        '#3e775c',
        '#305e48',
    ),
)
addf(
    'folder-templates',
    folder(
        rr(24, 24, 34, 34, 6)
        + rr(70, 24, 34, 34, 6, W, 'fill-opacity=".6"')
        + rr(24, 70, 34, 34, 6, W, 'fill-opacity=".6"')
        + rr(70, 70, 34, 34, 6)
    ),
)
addf(
    'folder-games',
    folder(S('M40 50v28M26 64h28') + ci(84, 54, 8) + ci(98, 74, 8), '#daa4b4', '#b06078', '#8f5063'),
)
addf(
    'folder-favorites folder-bookmark',
    folder(pa('M64 24l12 26 28 3-21 19 6 28-25-14-25 14 6-28-21-19 28-3z'), '#e9ba6a', '#c88d28', '#ab761a'),
)
addf(
    'folder-windows',
    folder(rr(26, 28, 34, 34, 5) + rr(68, 28, 34, 34, 5) + rr(26, 70, 34, 34, 5) + rr(68, 70, 34, 34, 5)),
)
addf(
    'folder-temp folder-recent document-open-recent-folder',
    folder(ring(64, 64, 38, W, 11) + S('M64 42v24l16 10', 10)),
)
for n, (a, b, c) in dict(
    red=('#e79d90', '#c45b48', '#9e4d3e'),
    green=('#91c4ac', '#3e775c', '#305e48'),
    yellow=('#ebc27b', '#d4972e', '#ad7c27'),
    orange=('#ebc27b', '#d7992f', '#b07e27'),
    violet=('#ddabba', '#b06078', '#8f5063'),
    grey=('#c8d1d4', '#849297', '#6d7b80'),
    black=('#717c7f', '#2f3638', '#1f2426'),
    magenta=('#e9a59a', '#ba5c4b', '#954b3e'),
    cyan=('#83c6c1', '#377f7a', '#2b6763'),
).items():
    addf('folder-' + n, folder('', a, b, c))


# trash
def trash(full):
    body = '<path d="M34 42l6 60q1 9 10 9h28q9 0 10-9l6-60z" fill="url(#t)"/>' + ''.join(
        ln(x1, 54, x2, 98, '#92a1a5', 4, 'stroke-opacity=".6"') for x1, x2 in ((50, 53), (64, 64), (78, 75))
    )
    pap = (
        '<path d="M40 34l12-16 16 6 14-8 8 18z" fill="#fff"/><path d="M52 18l16 6-4 12z" fill="#cfdbe1"/><path d="M82 16l8 18-14 2z" fill="#f0d19a"/>'
        if full
        else ''
    )
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{grad("t","#f9fbfb","#aebac1",0,0,1,1)}</defs><ellipse cx="64" cy="112" rx="28" ry="4" fill="#000" fill-opacity=".14"/>{pap}{body}<rect x="28" y="33" width="72" height="11" rx="5.500" fill="#e3e9eb"/><rect x="28" y="33" width="72" height="5" rx="2.500" fill="#fff" fill-opacity=".8"/>{"" if full else "<path d=&quot;M52 33v-4q0-6 6-6h12q6 0 6 6v4&quot; fill=&quot;none&quot; stroke=&quot;#e3e9eb&quot; stroke-width=&quot;6&quot;/>".replace("&quot;",chr(34))}</svg>'


addf('user-trash trash-empty', trash(False))
addf('user-trash-full', trash(True))


# drives
def drive(kind):
    a = {'usb': '#69a287', 'hdd': '#56a7cf', 'ssd': '#56a7cf', 'opt': '#bf778c', 'net': '#e2a53c'}[kind]
    if kind == 'usb':
        g = (
            rr(44, 20, 40, 28, 4, '#cad3d5')
            + rr(53, 28, 7, 9, 1.5, '#7e8d92')
            + rr(68, 28, 7, 9, 1.5, '#7e8d92')
            + rr(36, 44, 56, 66, 14, 'url(#t)')
            + ci(64, 90, 5, a)
        )
    elif kind == 'opt':
        g = (
            ci(64, 64, 48, 'url(#t)')
            + ci(64, 64, 48, 'none', 'stroke="#a0aeb2" stroke-width="2"')
            + ci(64, 64, 17, W)
            + ci(64, 64, 8, '#92a1a5')
            + st('M64 26a38 38 0 0 1 38 38', a, 5, 'stroke-opacity=".5"')
        )
    else:
        g = (
            rr(16, 34, 96, 62, 16, 'url(#t)')
            + rr(16, 34, 96, 40, 16, W, 'fill-opacity=".45"')
            + rr(30, 78, 46, 6, 3, '#9cabb0')
            + ci(94, 81, 5, a)
        )
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{grad("t","#f5f8f9","#b0bdc1",0,0,.6,1)}</defs><ellipse cx="64" cy="112" rx="42" ry="4" fill="#000" fill-opacity=".10"/>{g}</svg>'


D = {}
for n, k in {
    'drive-harddisk': 'hdd',
    'drive-harddisk-root': 'hdd',
    'drive-harddisk-solidstate': 'ssd',
    'drive-removable-media': 'usb',
    'drive-removable-media-usb': 'usb',
    'drive-removable-media-usb-pendrive': 'usb',
    'drive-optical': 'opt',
    'media-optical': 'opt',
    'folder-network-drive': 'net',
    'network-server': 'net',
}.items():
    D[n] = drive(k)


def device(g):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{grad("s","#69acd0","#4194be",0,0,1,1)}{grad("t","#f5f8f9","#b0bdc1",0,0,.6,1)}</defs>{g}</svg>'


comp = device(
    rr(12, 20, 104, 70, 10, '#2f3a3d')
    + rr(17, 25, 94, 60, 6, 'url(#s)')
    + logo(0, -9, 0.46, W)
    + pa('M52 90h24l4 16H48z', 'url(#t)')
    + rr(38, 104, 52, 7, 3.5, '#cad3d5')
)
lap = device(
    rr(20, 24, 88, 60, 8, '#2f3a3d')
    + rr(25, 29, 78, 50, 5, 'url(#s)')
    + logo(0, -10, 0.40, W)
    + pa('M8 88h112l-6 10q-2 3-6 3H20q-4 0-6-3z', 'url(#t)')
)
for n in 'computer video-display'.split():
    D[n] = comp
D['computer-laptop'] = lap
D['smartphone'] = D['phone-device'] = device(
    rr(38, 10, 52, 108, 13, '#2f3a3d') + rr(43, 16, 42, 96, 9, 'url(#s)') + rr(56, 20, 16, 4, 2, '#2f3a3d')
)


# ---- mimetypes
def mime(c1, c2, glyph, label=''):
    lab = (
        f'<g transform="translate(64 101)"><rect x="-26" y="-9" width="52" height="16" rx="5" fill="{c2}"/></g>'
        if False
        else ''
    )
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{grad('p','#ffffff','#f0f4f5')}{grad('c',c1,c2,0,0,1,1)}</defs><path d="M24 20q0-10 10-10h42l28 28v70q0 10-10 10H34q-10 0-10-10z" fill="#000" fill-opacity=".14" transform="translate(0 2)"/><path d="M24 20q0-10 10-10h42l28 28v70q0 10-10 10H34q-10 0-10-10z" fill="url(#p)"/><path d="M24.700 20q0-9.300 9.300-9.300h42L103.300 38v70q0 9.300-9.300 9.300H34q-9.300 0-9.300-9.300z" fill="none" stroke="#aebabd" stroke-opacity=".55" stroke-width="1.300"/><path d="M76 10l28 28H86q-10 0-10-10z" fill="url(#c)" fill-opacity=".45"/><g transform="translate(64 74) scale(.62) translate(-64 -64)">{glyph}</g></svg>'''


U = 'url(#c)'
G = dict(
    text=''.join(rr(20, y - 5, x - 16, 10, 5, U) for y, x in ((36, 104), (56, 92), (76, 104), (96, 70))),
    image=rr(16, 28, 96, 74, 14, U)
    + ci(44, 54, 9)
    + pa('M24 94l30-30 18 16 14-12 20 26z', W, 'fill-opacity=".95"'),
    audio=pa('M46 32l54-12v62a16 14 0 1 1-11-13.200V46L57 53v44a16 14 0 1 1-11-13.200z', U),
    video=ci(64, 64, 46, U) + pa('M52 44q0-5 5-3l30 19q5 4 0 8L57 87q-5 2-5-3z'),
    pdf=rr(12, 40, 104, 50, 14, U)
    + st('M30 76V54h9a7 7 0 0 1 0 14h-8M56 54v22h5a11 11 0 0 0 0-22zM86 76V54h14M86 65h11', W, 6),
    zip=''.join(rr(56 if i % 2 else 66, 12 + i * 11, 9, 8, 2, U) for i in range(5))
    + rr(50, 68, 30, 38, 9, U)
    + rr(60, 84, 10, 14, 5),
    code=st('M42 40L18 64l24 24M86 40l24 24-24 24M74 32L54 96', U, 10),
    exe=rr(12, 26, 104, 76, 13, U)
    + rr(12, 26, 104, 18, 9, W, 'fill-opacity=".35"')
    + rr(28, 56, 28, 28, 6)
    + rr(66, 57, 34, 7, 3.5)
    + rr(66, 73, 24, 7, 3.5, W, 'fill-opacity=".7"'),
    pkg=pa('M64 14l46 24v52L64 114 18 90V38z', U)
    + st('M20 39l44 23 44-23M64 62v50', W, 6, 'stroke-opacity=".85"')
    + st('M42 27l45 23', W, 6, 'stroke-opacity=".6"'),
    sheet=rr(14, 26, 100, 78, 10, U)
    + ''.join(ln(16, y, 112, y, W, 4) for y in (48, 68, 86))
    + ''.join(ln(x, 28, x, 102, W, 4) for x in (46, 80)),
    slides=rr(14, 24, 100, 66, 10, U)
    + rr(30, 58, 14, 20, 3)
    + rr(52, 46, 14, 32, 3)
    + rr(74, 36, 14, 42, 3)
    + ln(64, 92, 64, 106, U, 8),
    disc=ci(64, 64, 48, U) + ci(64, 64, 15) + ci(64, 64, 6, U),
    font=st('M26 102L60 26h8l34 76M40 76h48', U, 11),
    web=ring(64, 64, 44, U, 9) + st('M20 64h88M64 20q-26 44 0 88M64 20q26 44 0 88', U, 7),
    phone=rr(34, 10, 60, 108, 14, U) + rr(42, 24, 44, 76, 5, W, 'fill-opacity=".9"') + ci(64, 109, 4),
    window=rr(12, 26, 104, 76, 16, U)
    + ci(28, 40, 5)
    + ci(43, 40, 5)
    + ci(58, 40, 5)
    + pa('M54 58q0-4 4-2l22 13q3 2 0 5L58 87q-4 2-4-2z'),
    blank='',
)
M = {}


def m(names, k, a, b):
    for n in names.split():
        M[n] = mime(a, b, G[k])


m('text-plain text-x-generic text-x-log text-x-readme application-rtf text-rtf', 'text', '#94a6ac', '#697d83')
m('text-markdown text-x-tex', 'text', '#7bbada', '#5299bc')
m(
    'image-x-generic image-png image-jpeg image-gif image-svg+xml image-webp image-bmp',
    'image',
    '#e5af51',
    '#c95540',
)
m('audio-x-generic audio-mpeg audio-x-wav audio-flac audio-mp4 audio-ogg', 'audio', '#e6998c', '#c45744')
m('video-x-generic video-mp4 video-x-matroska video-webm', 'video', '#d69aac', '#a85a71')
m('application-pdf', 'pdf', '#e08170', '#ac4e3e')
m(
    'application-zip application-x-7z-compressed application-x-rar application-x-tar application-x-compressed-tar application-x-xz-compressed-tar application-x-bzip-compressed-tar application-x-archive package-x-generic-archive application-gzip application-vnd.rar application-x-bzip2-compressed-tar application-x-zstd-compressed-tar',
    'zip',
    '#e8b762',
    '#c78d2b',
)
m(
    'text-x-python text-x-csrc text-x-c++src text-css application-javascript application-json application-xml text-xml text-x-script text-x-java application-x-shellscript text-x-chdr application-x-yaml',
    'code',
    '#5fa6a2',
    '#2a625f',
)
m(
    'application-x-ms-dos-executable application-x-msdownload application-x-msi application-vnd.microsoft.portable-executable application-x-dosexec application-x-ms-shortcut',
    'exe',
    '#72b5d7',
    '#4684a4',
)
m(
    'application-x-deb application-vnd.debian.binary-package application-x-rpm package-x-generic application-vnd.flatpak application-vnd.flatpak.ref application-vnd.appimage application-x-iso9660-appimage application-x-java-archive application-x-executable application-x-sharedlib',
    'pkg',
    '#e9ba6a',
    '#b24f3e',
)
m(
    'application-vnd.oasis.opendocument.text application-msword application-vnd.openxmlformats-officedocument.wordprocessingml.document x-office-document',
    'text',
    '#6fb4d6',
    '#4487a9',
)
m(
    'application-vnd.oasis.opendocument.spreadsheet application-vnd.ms-excel application-vnd.openxmlformats-officedocument.spreadsheetml.sheet x-office-spreadsheet text-csv',
    'sheet',
    '#6dac8f',
    '#2e644a',
)
m(
    'application-vnd.oasis.opendocument.presentation application-vnd.ms-powerpoint application-vnd.openxmlformats-officedocument.presentationml.presentation x-office-presentation',
    'slides',
    '#e8b865',
    '#b14d3b',
)
m(
    'application-x-cd-image application-x-iso9660-image application-x-apple-diskimage application-x-raw-disk-image application-x-tern-pkg',
    'disc',
    '#95a6af',
    '#62787e',
)
m('font-x-generic font-ttf font-otf application-x-font-ttf', 'font', '#8cbfdb', '#4f87a5')
m('text-html application-xhtml+xml', 'web', '#72b5d7', '#4294bc')
m('application-x-tern-ipa application-vnd.android.package-archive', 'phone', '#89bdda', '#5ea0c4')
m('application-x-tern-macapp', 'window', '#8cbfdb', '#528fb0')
m('unknown application-octet-stream application-x-zerosize', 'blank', '#aebbc2', '#97a6aa')


def av(a, b):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>{grad("b",a,b,0,0,1,1)}</defs><circle cx="64" cy="64" r="62" fill="url(#b)"/><circle cx="64" cy="51" r="21" fill="#fff" fill-opacity=".95"/><path d="M24 108q3-33 40-33t40 33a62 62 0 0 1-80 0z" fill="#fff" fill-opacity=".95"/></svg>'


P = {
    'user-identity': av('#8cbfdb', '#4194be'),
    'avatar-default': av('#8cbfdb', '#4194be'),
    'user-guest': av('#aebbc2', '#809094'),
}
B = {'start-here-kde': None, 'start-here': None, 'tern-logo': None}
for k in B:
    B[k] = (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">{logo(0,0,1.12)}</svg>'
    )
MONO = {
    'tern-logo-white': f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">{logo(0,0,1.12,W)}</svg>'
}
B.update(MONO)
LIGHT = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">{logo(0,0,1.12,tone="light")}</svg>'
B['tern-logo-light'] = LIGHT
# the Start button is a glass ball
ORB = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128"><defs>'
    '<radialGradient id="o" cx=".5" cy=".95" r=".95"><stop offset="0" stop-color="#8fe3ff"/><stop offset=".45" stop-color="#2b86d6"/>'
    '<stop offset="1" stop-color="#0b2f66"/></radialGradient><linearGradient id="c" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#fff" stop-opacity=".92"/><stop offset="1" stop-color="#fff" stop-opacity=".1"/></linearGradient></defs>'
    '<circle cx="64" cy="66" r="59" fill="#000" fill-opacity=".25"/><circle cx="64" cy="64" r="58" fill="url(#o)"/>'
    + logo(0, 3, 0.74, W)
    + '<path d="M17 50C20 24 40 11 64 11s44 13 47 39Q64 70 17 50z" fill="url(#c)"/>'
    '<circle cx="64" cy="64" r="58" fill="none" stroke="#0a2a58" stroke-width="2.4"/></svg>'
)
B['tern-start'] = ORB


# ---- line icons (follow the text colour)
def sym(g):
    g = g.replace("fill='x'", 'class="ColorScheme-Text" fill="currentColor"')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><defs><style type="text/css" id="current-color-scheme">.ColorScheme-Text{{color:#242728}}</style></defs>{g}</svg>'


def L(d, w=1.9):
    return f'<path d="{d}" fill="none" class="ColorScheme-Text" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def FL(d):
    return f'<path d="{d}" class="ColorScheme-Text" fill="currentColor"/>'


def CI(x, y, r, f=False):
    return f'<circle cx="{x}" cy="{y}" r="{r}" class="ColorScheme-Text" ' + (
        'fill="currentColor"/>' if f else 'fill="none" stroke="currentColor" stroke-width="1.9"/>'
    )


SY = dict(
    air=FL(
        'M12 2c1 0 1.600 1 1.600 2.400V9l7.400 4.600v2L13.600 13.400V18l2.400 1.800v1.500L12 20.200l-4 1.100v-1.500L10.400 18v-4.600L3 15.600v-2L10.400 9V4.400C10.400 3 11 2 12 2z'
    ),
    hot=CI(12, 11, 1.9, True)
    + L('M8.300 14.700a5.200 5.200 0 1 1 7.400 0M5.500 17.500a9.200 9.200 0 1 1 13 0M12 14v7'),
    wifi=L('M2.800 9.300q9.200-7.800 18.400 0M6 12.800q6-5 12 0M9.100 16.200q2.900-2.400 5.800 0', 2.1)
    + CI(12, 19.4, 1.5, True),
    bt=L('M7 7.500l10 9-5 4.500V3l5 4.500-10 9'),
    focus=L('M20 14.500A8.500 8.500 0 1 1 9.500 4 7 7 0 0 0 20 14.500z'),
    dark=CI(12, 12, 8.6) + FL('M12 4.300a7.700 7.700 0 0 1 0 15.400z'),
    night=CI(12, 12, 4)
    + L(
        'M12 3v1.800M12 19.200V21M3 12h1.800M19.200 12H21M5.600 5.600l1.300 1.300M17.100 17.100l1.300 1.300M5.600 18.400l1.300-1.300M17.100 6.900l1.300-1.300'
    ),
    awake=L(
        'M5 9h11v6a4.500 4.500 0 0 1-4.500 4.500h-2A4.500 4.500 0 0 1 5 15zM16 10.500h1.500a2.500 2.500 0 0 1 0 5H16M8.500 3v2.500M12.500 3v2.500'
    ),
    light=L(
        'M9 21h6M9.500 18h5M12 3a6.300 6.300 0 0 1 3.700 11.400c-.8.600-1.200 1.300-1.200 2.100v1.500h-5v-1.500c0-.8-.400-1.500-1.200-2.100A6.300 6.300 0 0 1 12 3z'
    ),
    timer=CI(12, 13, 7.8) + L('M12 8.800V13l2.800 1.800M9.500 2.500h5'),
    calc=L(
        'M6.500 3h11q1.500 0 1.500 1.500v15q0 1.500-1.500 1.500h-11Q5 21 5 19.500v-15Q5 3 6.500 3zM8.500 7h7'
    )
    + ''.join(CI(x, y, 1.05, True) for x in (8.6, 12, 15.4) for y in (11.5, 14.7, 17.900)),
    camera=L(
        'M4.500 7.500h3L9 5h6l1.500 2.500h3Q21 7.500 21 9v8.500q0 1.500-1.500 1.500h-15Q3 19 3 17.500V9q0-1.500 1.500-1.500z'
    )
    + CI(12, 13, 3.4),
    shot=L(
        'M4 8V5.500Q4 4 5.500 4H8M16 4h2.500Q20 4 20 5.500V8M20 16v2.500q0 1.500-1.500 1.500H16M8 20H5.500Q4 20 4 18.500V16'
    )
    + CI(12, 12, 3.200),
    record=CI(12, 12, 8.6) + CI(12, 12, 4.4, True),
    text=L(
        'M4 8V5.500Q4 4 5.500 4H8M16 4h2.500Q20 4 20 5.500V8M20 16v2.500q0 1.500-1.500 1.500H16M8 20H5.500Q4 20 4 18.500V16M8.500 9h7M12 9v7'
    ),
    power=L('M4.700 17.500a8.500 8.500 0 1 1 14.600 0M12 13.500l3.800-5') + CI(12, 14, 1.6, True),
    lock=L(
        'M6.500 10.500h11Q19 10.500 19 12v7q0 1.500-1.500 1.500h-11Q5 20.500 5 19v-7q0-1.500 1.500-1.500zM8 10.500V7.500a4 4 0 0 1 8 0v3'
    ),
    phone=L(
        'M8 2.500h8q1.500 0 1.500 1.500v16q0 1.500-1.500 1.500H8Q6.500 21.500 6.500 20V4Q6.500 2.500 8 2.500zM11 18.500h2'
    ),
    mic=L(
        'M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5.500 11a6.500 6.500 0 0 0 13 0M12 17.500V21M4 3l16 18'
    ),
    qr=L('M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h2.500v2.500M20 14v6h-3.500M14 20h0'),
    note=L(
        'M5.500 4h13Q20 4 20 5.500v9L14.500 20h-9Q4 20 4 18.500v-13Q4 4 5.500 4zM20 14.500h-4q-1.500 0-1.500 1.500v4M8 8.500h8M8 12h5'
    ),
    maps=L('M12 21.500S5 15 5 9.700a7 7 0 0 1 14 0C19 15 12 21.500 12 21.500z') + CI(12, 9.7, 2.4),
    tv=L('M4.500 7h15Q21 7 21 8.500v9q0 1.500-1.500 1.500h-15Q3 19 3 17.500v-9Q3 7 4.500 7zM8 3l4 4 4-4'),
    tasks=L('M3 13h4l2.500-7 4.500 12 2.500-7 1 2H21'),
    users=CI(9, 8, 3.4)
    + L(
        'M3 20c0-4 2.500-6 6-6s6 2 6 6M15.500 4.900a3.400 3.400 0 0 1 0 6.200M17.500 14.500c2.300.8 3.500 2.700 3.500 5.500'
    ),
    cast=L(
        'M4.500 4.500h15Q21 4.500 21 6v9q0 1.500-1.500 1.500h-15Q3 16.500 3 15V6q0-1.500 1.500-1.500zM8.500 20h7'
    ),
    bright=CI(12, 12, 4.2)
    + L(
        'M12 2.800v2M12 19.200v2M2.800 12h2M19.200 12h2M5.500 5.500l1.400 1.400M17.100 17.100l1.400 1.400M5.500 18.500l1.400-1.400M17.100 6.900l1.400-1.400'
    ),
    vol=FL('M3.500 9.500h3.700L12 5.500v13l-4.800-4H3.500q-.800 0-.800-.800v-3.400q0-.800.800-.800z')
    + L('M15.300 9.200q2 2.800 0 5.600M18 6.800q3.800 5.200 0 10.400'),
    mute=FL('M3.500 9.500h3.700L12 5.500v13l-4.800-4H3.500q-.800 0-.800-.800v-3.400q0-.800.800-.800z')
    + L('M15.500 9.500l5 5M20.500 9.500l-5 5'),
)
SY = {'tern-sym-' + k: sym(v) for k, v in SY.items()}


def write(theme, inherits, name, places):
    root = f'{OUT}/{theme}'
    shutil.rmtree(root, ignore_errors=True)
    for sub, dic in (
        ('apps', A),
        ('places', {**F, **places}),
        ('devices', D),
        ('actions', SY),
        ('mimetypes', M),
        ('status', P),
    ):
        os.makedirs(f'{root}/{sub}/scalable', exist_ok=True)
        for n, s in dic.items():
            open(f'{root}/{sub}/scalable/{n}.svg', 'w').write(s)
    os.symlink('../../status/scalable/user-identity.svg', f'{root}/apps/scalable/user-identity.svg')
    subs = 'apps places devices mimetypes status actions'.split()
    ctx = dict(
        apps='Applications',
        places='Places',
        devices='Devices',
        mimetypes='MimeTypes',
        status='Status',
        actions='Actions',
    )
    t = (
        f'[Icon Theme]\nName={name}\nComment=Tern OS icons\nInherits={inherits}\nExample=folder\nFollowsColorScheme=true\nDesktopDefault=64\nToolbarDefault=22\nMainToolbarDefault=22\nSmallDefault=16\nPanelDefault=48\nDialogDefault=32\nDirectories='
        + ','.join(s + '/scalable' for s in subs)
        + '\n'
    )
    for s in subs:
        t += f'\n[{s}/scalable]\nSize=64\nContext={ctx[s]}\nType=Scalable\nMinSize={16 if s not in("devices","actions") else (8 if s=="actions" else 24)}\nMaxSize=1024\n'
    open(f'{root}/index.theme', 'w').write(t)


write('Tern', 'breeze,Adwaita,hicolor', 'Tern', B)
write(
    'Tern-dark',
    'breeze-dark,Adwaita,hicolor',
    'Tern Dark',
    {**B, **{k: LIGHT for k in ('start-here-kde', 'start-here', 'tern-logo')}},
)
# contact sheet
if len(sys.argv) > 2:
    items = [x for x in list({v: k for k, v in A.items()}.values())] + [
        'folder',
        'folder-documents',
        'folder-download',
        'folder-music',
        'folder-pictures',
        'folder-videos',
        'user-desktop',
        'user-home',
        'folder-publicshare',
        'folder-games',
        'user-trash',
        'user-trash-full',
        'drive-harddisk',
        'drive-removable-media',
        'drive-optical',
        'computer',
        'computer-laptop',
        'smartphone',
        'text-plain',
        'image-png',
        'audio-mpeg',
        'video-mp4',
        'application-pdf',
        'application-zip',
        'text-x-python',
        'application-x-msi',
        'application-x-deb',
        'application-msword',
        'text-csv',
        'application-vnd.ms-powerpoint',
        'application-x-cd-image',
        'font-ttf',
        'text-html',
        'application-x-tern-ipa',
        'application-x-tern-macapp',
        'user-identity',
        'start-here',
    ]
    allm = {**A, **F, **D, **M, **P, **B}
    cols = 13
    cell = 104
    import re

    out = ''
    for i, n in enumerate(items):
        s = re.sub(r'id="(\w+)"', rf'id="\1_{i}"', allm[n])
        s = re.sub(r'url\(#(\w+)\)', rf'url(#\1_{i})', s)
        s = s.replace(
            'width="128" height="128"',
            f'x="{(i%cols)*cell+8}" y="{(i//cols)*cell+8}" width="88" height="88"',
            1,
        )
        out += s
    h = ((len(items) - 1) // cols + 1) * cell
    open(sys.argv[2], 'w').write(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{cols*cell}" height="{h}"><rect width="100%" height="100%" fill="#c2d1d8"/>{out}</svg>'
    )
    print(len(items), 'unique')
