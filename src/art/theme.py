#!/usr/bin/env python3
"""Tern OS Plasma theme (panel/dialog/task SVGs) + colour schemes."""

import os, sys, json, math

OUT = sys.argv[1]
CSS = '<style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#1f2529}.ColorScheme-Background{color:#f6f8f9}.ColorScheme-Highlight{color:#2b7cd3}</style>'


def bb(id, x, y, w, h):
    return (
        f'<rect id="{id}" x="{x}" y="{y}" width="{w}" height="{h}" fill="#f0f" fill-opacity="0"/>'
        if False
        else f'<rect id="{id}" x="{x}" y="{y}" width="{w}" height="{h}" fill="#a84563"/>'
    )


def nine(prefix, x0, y0, r, fill, line=None, ox=0, L=40, tight=0):
    """nine-patch rounded rect; the hairline is a filled band so element bounds stay exact"""
    k = 0.5523
    p = prefix
    a = x0
    b = y0
    c = a + r
    d = c + L
    e = d + r
    f = b + r
    g = f + L
    h = g + r

    def paint(q):
        return (
            f'class="ColorScheme-{q[0]}" fill="currentColor" fill-opacity="{q[1]}"'
            if q[0] in ('Text', 'Background', 'Highlight')
            else f'fill="{q[0]}" fill-opacity="{q[1]}"'
        )

    F = paint(fill)
    LN = paint(line) if line else ''

    def corner(sx, sy, cx, cy):  # cx,cy = inner corner; sx,sy = direction to the outside
        def arc(R):
            return (
                f'{cx+sx*R:.3f} {cy}',
                f'C{cx+sx*R:.3f} {cy+sy*R*k:.3f} {cx+sx*R*k:.3f} {cy+sy*R:.3f} {cx} {cy+sy*R:.3f}',
            )

        o, oc = arc(r - tight)
        full = f'M{o}{oc}L{cx} {cy}Z'
        R = r - 1
        band = f'M{o}{oc}L{cx} {cy+sy*R:.3f}C{cx+sx*R*k:.3f} {cy+sy*R:.3f} {cx+sx*R:.3f} {cy+sy*R*k:.3f} {cx+sx*R:.3f} {cy}Z'
        return full, band

    out = [
        ('topleft', *corner(-1, -1, c, f)),
        ('topright', *corner(1, -1, d, f)),
        ('bottomleft', *corner(-1, 1, c, g)),
        ('bottomright', *corner(1, 1, d, g)),
        ('top', f'M{c} {b}H{d}V{f}H{c}Z', f'M{c} {b}H{d}V{b+1}H{c}Z'),
        ('bottom', f'M{c} {g}H{d}V{h}H{c}Z', f'M{c} {h-1}H{d}V{h}H{c}Z'),
        ('left', f'M{a} {f}H{c}V{g}H{a}Z', f'M{a} {f}H{a+1}V{g}H{a}Z'),
        ('right', f'M{d} {f}H{e}V{g}H{d}Z', f'M{e-1} {f}H{e}V{g}H{e-1}Z'),
        ('center', f'M{c} {f}H{d}V{g}H{c}Z', ''),
    ]
    # a shrunken corner still has to report its full size
    hold = {'topleft': (a, b), 'topright': (d, b), 'bottomleft': (a, g), 'bottomright': (d, g)} if tight else {}
    frame = {
        n: f'<rect x="{x}" y="{y}" width="{r}" height="{r}" fill="#000" fill-opacity="0"/>' for n, (x, y) in hold.items()
    }
    return ''.join(
        f'<g id="{p}{n}">{frame.get(n, "")}<path d="{q}" {F}/>' + (f'<path d="{l}" {LN}/>' if line and l else '') + '</g>'
        for n, q, l in out
    )


def shadow(x0, y0, r, P, k, off=0):
    T = P + r
    L = 40
    stops = (
        lambda: f'<stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="{(r-1.2)/T:.3f}" stop-color="#000" stop-opacity="0"/>'
        + ''.join(
            f'<stop offset="{(r+(P)*t)/T:.3f}" stop-color="#000" stop-opacity="{k*math.exp(-(t*2.35)**2/1.6)*(1-t**6):.4f}"/>'
            for t in [i / 12 for i in range(13)]
        )
    )
    ls = ''.join(
        f'<stop offset="{t:.3f}" stop-color="#000" stop-opacity="{k*math.exp(-(t*2.35)**2/1.6)*(1-t**6):.4f}"/>'
        for t in [i / 12 for i in range(13)]
    )
    d = ''
    o = ''
    a, b = x0, y0
    cx, cy = a + T, b + T
    ex, ey = cx + L, cy + L
    for n, (X, Y, gx, gy) in dict(
        topleft=(a, b, cx, cy),
        topright=(ex, b, ex, cy),
        bottomleft=(a, ey, cx, ey),
        bottomright=(ex, ey, ex, ey),
    ).items():
        d += f'<radialGradient id="R{n}" gradientUnits="userSpaceOnUse" cx="{gx}" cy="{gy}" r="{T}">{stops()}</radialGradient>'
        o += f'<rect id="shadow-{n}" x="{X}" y="{Y}" width="{T}" height="{T}" fill="url(#R{n})"/>'
    for n, (X, Y, W, H, x1, y1, x2, y2) in dict(
        top=(cx, b, L, P, 0, b + P, 0, b),
        bottom=(cx, ey + r, L, P, 0, ey + r, 0, ey + r + P),
        left=(a, cy, P, L, a + P, 0, a, 0),
        right=(ex + r, cy, P, L, ex + r, 0, ex + r + P, 0),
    ).items():
        d += f'<linearGradient id="L{n}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{ls}</linearGradient>'
        o += f'<rect id="shadow-{n}" x="{X}" y="{Y}" width="{W}" height="{H}" fill="url(#L{n})"/>'
    o += bb('shadow-center', cx, cy, L, L).replace('#a84563', '#000" fill-opacity="0')
    for n, (w, h) in dict(top=(4, P), bottom=(4, P), left=(P, 4), right=(P, 4)).items():
        o += bb(f'shadow-hint-{n}-margin', a - 60, b, w, h)
    return f'<defs>{d}</defs>' + o


def hints(m, x=0, y=-80, pre=''):
    t, rr, b, l = m
    return (
        bb(f'{pre}hint-top-margin', x, y, 4, t)
        + bb(f'{pre}hint-bottom-margin', x + 10, y, 4, b)
        + bb(f'{pre}hint-left-margin', x + 20, y, l, 4)
        + bb(f'{pre}hint-right-margin', x + 50, y, rr, 4)
    )


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="900" height="900" viewBox="-200 -200 1100 1100">{CSS}{body}</svg>'


def w(path, s):
    p = f'{OUT}/desktoptheme/tern/{path}.svg'
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'w').write(s)


def bgfile(r, op, m, P=34, k=0.30, off=8, line=('Text', 0.13), thick=None):
    b = (
        nine('', 0, 0, r, ('Background', op), line)
        + nine('mask-', 200, 0, r, ('#000', 1), tight=1.6)
        + shadow(400, 0, r, P, k, off)
        + hints(m)
    )
    if thick:
        b += bb('thick-center', 0, -150, 4, 4) + hints(thick, 0, -140, 'thick-')
    return svg(b)


for d, op_p, op_d in (
    ('', 0.84, 0.95),       # no compositor effects: nearly solid
    ('translucent/', 0.03, 0.03),   # native/glass draws the glass itself
    ('solid/', 0.90, 0.98),
    ('opaque/', 1, 1),
):
    w(
        d + 'widgets/panel-background',
        bgfile(19, op_p, (2, 8, 2, 8), 20, 0.15, 3, ('Text', 0.08), (5, 10, 5, 10)),
    )
    w(d + 'dialogs/background', bgfile(16, op_d, (8, 8, 8, 8), 44, 0.34, 12))
    w(d + 'widgets/tooltip', bgfile(11, op_d, (7, 8, 7, 8), 22, 0.26, 5))
    w(d + 'widgets/background', bgfile(20, min(1, op_d), (12, 12, 12, 12), 26, 0.24, 6))
w('widgets/translucentbackground', bgfile(20, 0.45, (12, 12, 12, 12), 26, 0.18, 6))


# dock items: hover plate + short running pill
def task(pre, x, y, plate, pill, R=13, L=16, edge='bottom'):
    s = nine(pre, x, y, R, plate if plate else ('#000', 0), None, L=L)
    if not pill:
        return s
    cls, op, long = pill
    c = x + R
    d = c + L
    e = d + R
    f = y + R
    g = f + L
    h = g + R
    q = f'class="ColorScheme-{cls}" fill="currentColor" fill-opacity="{op}"'
    tk = 3.2
    add = ''
    cap = tk / 2
    if edge in ('bottom', 'top'):
        Y = h - tk - 0.4 if edge == 'bottom' else y + 0.4
        A = {
            f'{pre}{edge}': f'<rect x="{c}" y="{Y}" width="{L}" height="{tk}" {q}/>',
            f'{pre}{edge}left': f'<path d="M{c} {Y}a{cap} {cap} 0 0 0 0 {tk}z" {q}/>',
            f'{pre}{edge}right': f'<path d="M{d} {Y}a{cap} {cap} 0 0 1 0 {tk}z" {q}/>',
        }
    else:
        X = x + 0.4 if edge == 'left' else e - tk - 0.4
        A = {
            f'{pre}{edge}': f'<rect x="{X}" y="{f}" width="{tk}" height="{L}" {q}/>',
            f'{pre}top{edge}': f'<path d="M{X} {f}a{cap} {cap} 0 0 1 {tk} 0z" {q}/>',
            f'{pre}bottom{edge}': f'<path d="M{X} {g}a{cap} {cap} 0 0 0 {tk} 0z" {q}/>',
        }
    for k, v in A.items():
        i = s.index(f'<g id="{k}">') + len(f'<g id="{k}">')
        j = s.index('</g>', i)
        s = s[:j] + v + s[j:]
    return s


b = ''
yy = 0
for edge, pp in (('bottom', ''), ('top', 'north-'), ('left', 'west-'), ('right', 'east-')):
    xx = 0
    for n, plate, pill in (
        ('normal', None, ('Text', 0.45, 0)),
        ('hover', ('Text', 0.10), ('Text', 0.45, 0)),
        ('focus', ('Text', 0.13), ('Highlight', 1, 1)),
        ('minimized', None, ('Text', 0.22, 0)),
        ('attention', ('Highlight', 0.30), ('Highlight', 1, 1)),
        ('progress', ('Highlight', 0.35), None),
    ):
        b += task(pp + n + '-', xx, yy, plate, pill, edge=edge) + hints(
            (6, 5, 6, 5), xx + 300, yy - 90, pp + n + '-'
        )
        xx += 60
    yy += 60
b += hints((5, 5, 5, 5))
for a in ('group-expander-top', 'group-expander-bottom', 'group-expander-left', 'group-expander-right'):
    b += f'<rect id="{a}" x="{500+hash(a)%7}" y="{len(a)*9}" width="7" height="4" rx="2" class="ColorScheme-Text" fill="currentColor" fill-opacity=".0"/>'
w('widgets/tasks', svg(b))
v = ''
for i, (n, f, l) in enumerate(
    (
        ('normal', ('#000', 0), None),
        ('hover', ('Text', 0.09), None),
        ('selected', ('Highlight', 0.95), None),
        ('selected+hover', ('Highlight', 1), None),
    )
):
    v += nine(n + '-', i * 80, 0, 9, f, l) + hints((5, 6, 5, 6), i * 90, -80, n + '-')
w('widgets/viewitem', svg(v))


# crisp line icons for sound, Wi-Fi, wired and Bluetooth in the bar
def lp(d, o=1, w=1.9):
    return f'<path d="{d}" fill="none" class="ColorScheme-Text" stroke="currentColor" stroke-width="{w}" stroke-opacity="{o}" stroke-linecap="round" stroke-linejoin="round"/>'


def fp(d, o=1):
    return f'<path d="{d}" class="ColorScheme-Text" fill="currentColor" fill-opacity="{o}"/>'


def ic(items):
    o = ''
    n = 0
    for ids, g in items:
        for i in ids:
            for pre, sz in (('', 24), ('22-22-', 22), ('16-16-', 16)):
                o += f'<g id="{pre}{i}" transform="translate({(n%30)*30} {n//30*30}) scale({sz/24:.4f})"><rect width="24" height="24" fill="#000" fill-opacity="0"/>{g}</g>'
                n += 1
    return svg(o)


SP = 'M3.5 9.5h3.700L12 5.500v13l-4.800-4H3.500q-.8 0-.8-.8v-3.400q0-.8.8-.8z'
w(
    'icons/audio',
    ic(
        [
            (['audio-volume-muted'], fp(SP) + lp('M15.500 9.500l5 5M20.500 9.500l-5 5')),
            (
                ['audio-volume-low'],
                fp(SP) + lp('M15.300 9.200q2 2.800 0 5.600') + lp('M18 6.800q3.800 5.200 0 10.400', 0.25),
            ),
            (
                ['audio-volume-medium'],
                fp(SP) + lp('M15.300 9.200q2 2.800 0 5.600') + lp('M18 6.800q3.800 5.200 0 10.400', 0.45),
            ),
            (
                ['audio-volume-high'],
                fp(SP) + lp('M15.300 9.200q2 2.800 0 5.600M18 6.800q3.800 5.200 0 10.400'),
            ),
        ]
    ),
)


def wf(n, x=''):
    a = lambda k: 1 if n >= k else 0.25
    return (
        lp('M2.800 9.300q9.200-7.800 18.400 0', a(80), 2.1)
        + lp('M6 12.800q6-5 12 0', a(50), 2.1)
        + lp('M9.100 16.200q2.900-2.400 5.800 0', a(20), 2.1)
        + '<circle cx="12" cy="19.400" r="1.500" class="ColorScheme-Text" fill="currentColor"/>'
        + x
    )


WI = []
for q in (100, 80, 60, 40, 20, 0):
    WI += [
        (
            [f'network-wireless-{q}', f'network-wireless-{q}-locked', f'network-wireless-connected-{q:02d}'],
            wf(q),
        ),
        ([f'network-wireless-{q}-limited'], wf(q, lp('M20.500 13v4M20.500 20v.1', 1, 2.2))),
    ]
WI += [(['network-wireless-available', 'network-wireless-on'], wf(0))]
EN = 'M12 3.500h0M8.500 4h7q1 0 1 1v4q0 1-1 1h-7q-1 0-1-1V5q0-1 1-1zM12 10v4M5.500 17v-1.500q0-1.500 1.500-1.500h10q1.500 0 1.500 1.500V17M4 17h3v3H4zM17 17h3v3h-3z'
BT = 'M7 7.500l10 9-5 4.500V3l5 4.500-10 9'
WI += [
    (['network-wired-activated', 'network-wired-activated-locked'], lp(EN)),
    (['network-wired-available', 'network-wired-activated-limited'], lp(EN, 0.45)),
    (['network-bluetooth'], lp(BT, 0.55)),
    (['network-bluetooth-activated'], lp(BT)),
]
w('icons/network', ic(WI))
T = f'{OUT}/desktoptheme/tern'
json.dump(
    {
        "KPlugin": {
            "Id": "tern",
            "Name": "Tern",
            "Description": "Glass panels for Tern OS",
            "License": "GPL-3.0-or-later",
            "EnabledByDefault": True,
            "Version": "1.0",
            "Authors": [{"Name": "Tern OS"}],
        },
        "X-Plasma-API": "5.0",
    },
    open(T + '/metadata.json', 'w'),
)
open(T + '/metadata.desktop', 'w').write(
    '[Desktop Entry]\nName=Tern\nType=Service\nX-KDE-ServiceTypes=Plasma/Theme\nX-KDE-PluginInfo-Name=tern\nX-KDE-PluginInfo-Version=1.0\nX-Plasma-API=5.0\n'
)
open(T + '/plasmarc', 'w').write(
    '[ContrastEffect]\nenabled=false\ncontrast=0.35\nintensity=1.15\nsaturation=1.9\n\n[AdaptiveTransparency]\nenabled=true\n'
)
import shutil, re

S_ = T + '-solid'
shutil.rmtree(S_, ignore_errors=True)
shutil.copytree(T, S_)
for d in ('', 'translucent/', 'solid/'):
    for f in ('widgets/panel-background', 'dialogs/background', 'widgets/tooltip', 'widgets/background'):
        shutil.copy(f'{T}/opaque/{f}.svg', f'{S_}/{d}{f}.svg')
for f in ('metadata.json', 'metadata.desktop'):
    t = (
        open(f'{S_}/{f}')
        .read()
        .replace('"tern"', '"tern-solid"')
        .replace('"Tern"', '"Tern Solid"')
        .replace('Name=Tern', 'Name=Tern Solid')
        .replace('Name=tern', 'Name=tern-solid')
    )
    open(f'{S_}/{f}', 'w').write(t)
# early-2000s jelly: bright pinstriped plastic
J_ = T + '-jelly'
shutil.rmtree(J_, ignore_errors=True)
shutil.copytree(T, J_)


PLASTIC = {'': (0.72, 0.93), 'translucent/': (0.46, 0.72)}


def stripes(path, op):
    t = open(path).read()
    m = re.search(r'<g id="center"><path d="M([\d.]+) ([\d.]+)H([\d.]+)V([\d.]+)', t)
    x, y, x2, y2 = map(float, m.groups())
    lines = ''.join(
        f'<rect x="{x}" y="{y+i}" width="{x2-x}" height="2" class="ColorScheme-Text" fill="currentColor" fill-opacity="{op}"/>'
        for i in range(0, int(y2 - y), 4)
    )
    i = t.index('</g>', m.start())
    return t[:i] + lines + t[i:].replace('</svg>', bb('hint-tile-center', -120, -120, 4, 4) + '</svg>', 1)


for d in ('', 'translucent/', 'solid/', 'opaque/'):
    for f in ('widgets/panel-background', 'dialogs/background'):
        q = f'{J_}/{d}{f}.svg'
        if d in PLASTIC:
            a = PLASTIC[d][f.startswith('dialogs')]
            s = open(q).read()
            i, j = s.index('<g id="topleft">') if '<g id="topleft">' in s else 0, s.index('mask-')
            open(q, 'w').write(s[:i] + re.sub(r'fill-opacity="(0\.84|0\.95|0\.03)"', f'fill-opacity="{a}"', s[i:j]) + s[j:])
        n = stripes(q, 0.05)
        open(q, 'w').write(n)
for f in ('metadata.json', 'metadata.desktop'):
    t = (
        open(f'{J_}/{f}')
        .read()
        .replace('"tern"', '"tern-jelly"')
        .replace('"Tern"', '"Tern Jelly"')
        .replace('Name=Tern', 'Name=Tern Jelly')
        .replace('Name=tern', 'Name=tern-jelly')
    )
    open(f'{J_}/{f}', 'w').write(t)


# colour schemes
def rgb(h):
    return ','.join(str(int(h[i : i + 2], 16)) for i in (1, 3, 5))


def scheme(name, c):
    s = ''
    for g, (bgc, alt, fg) in dict(
        Window=(c['win'], c['win2'], c['fg']),
        View=(c['view'], c['view2'], c['fg']),
        Button=(c['btn'], c['btn2'], c['fg']),
        Selection=(c['acc'], c['acc'], '#ffffff'),
        Tooltip=(c['win'], c['win2'], c['fg']),
        Complementary=(c['cmp'], c['cmp2'], '#f6f9f9'),
        Header=(c['head'], c['win2'], c['fg']),
    ).items():
        sel = g == 'Selection'
        s += f"[Colors:{g}]\nBackgroundNormal={rgb(bgc)}\nBackgroundAlternate={rgb(alt)}\nDecorationFocus={rgb(c['acc'])}\nDecorationHover={rgb(c['acc'])}\nForegroundNormal={rgb(fg)}\nForegroundActive={rgb('#ffffff' if sel else c['acc'])}\nForegroundInactive={rgb('#e9f2f5' if sel else c['dim'])}\nForegroundLink={rgb('#ffffff' if sel else c['acc'])}\nForegroundVisited={rgb('#bedbea' if sel else '#c2788e')}\nForegroundNegative={rgb('#c45b48')}\nForegroundNeutral={rgb('#d0942c')}\nForegroundPositive={rgb('#3e775c')}\n\n"
    s += f"[Colors:Header][Inactive]\nBackgroundNormal={rgb(c['win'])}\nBackgroundAlternate={rgb(c['win2'])}\nForegroundNormal={rgb(c['fg'])}\nForegroundInactive={rgb(c['dim'])}\n\n"
    s += f"[ColorEffects:Disabled]\nColor=56,56,56\nColorAmount=0\nColorEffect=0\nContrastAmount=0.65\nContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n\n[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=112,111,110\nColorAmount=0.025\nColorEffect=2\nContrastAmount=0.1\nContrastEffect=2\nEnable=false\nIntensityAmount=0\nIntensityEffect=0\n\n[General]\nColorScheme={name.replace(' ','')}\nName={name}\nshadeSortColumn=true\n\n[KDE]\ncontrast=1\n\n[WM]\nactiveBackground={rgb(c['head'])}\nactiveBlend={rgb(c['head'])}\nactiveForeground={rgb(c['fg'])}\ninactiveBackground={rgb(c['win'])}\ninactiveBlend={rgb(c['win'])}\ninactiveForeground={rgb(c['dim'])}\nactiveFont=DejaVu Sans Condensed,10,-1,5,63,0,0,0,0,0\n"
    os.makedirs(f'{OUT}/color-schemes', exist_ok=True)
    open(f"{OUT}/color-schemes/{name.replace(' ','')}.colors", 'w').write(s)


scheme(
    'Tern Light',
    dict(
        win='#ececec',
        win2='#e0e4e8',
        view='#ffffff',
        view2='#eef4fb',
        btn='#f3f4f5',
        btn2='#dde2e6',
        fg='#141414',
        dim='#5f6568',
        acc='#2b7cd3',
        cmp='#23292b',
        cmp2='#2f3638',
        head='#dfe3e7',
    ),
)
scheme(
    'Tern Dark',
    dict(
        win='#2b2e31',
        win2='#33373b',
        view='#1f2123',
        view2='#25282b',
        btn='#43494e',
        btn2='#4d545a',
        fg='#eef3f5',
        dim='#a1adb1',
        acc='#4a97e6',
        cmp='#16191a',
        cmp2='#232829',
        head='#3a3f44',
    ),
)
