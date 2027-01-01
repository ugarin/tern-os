#!/usr/bin/env python3
"""Wallpapers for Tern OS.

Coastal scenes built like a screen print: a few flat inks, cut-paper edges,
and grain instead of gradients. Day and Night are the same bay, twelve hours
apart, so switching to dark mode feels like the sun going down.
"""

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
W, H = 2560, 1600
rng = np.random.default_rng(1897)


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (1, 3, 5)], float)


def make_grain():
    """Speckle with a little clumping, so it reads as ink and not as noise."""
    fine = rng.random((H, W))
    soft = Image.fromarray((rng.random((H, W)) * 255).astype("uint8"))
    soft = np.asarray(soft.filter(ImageFilter.GaussianBlur(1.1)), float)
    soft = (soft - soft.min()) / (soft.max() - soft.min())
    mix = fine * 0.45 + soft * 0.55
    return mix.argsort(axis=None).argsort().reshape(H, W) / mix.size


GRAIN = make_grain()
YY, XX = np.mgrid[0:H, 0:W]


def wobble(seed, rough, points=9):
    """A hand-cut edge: a few big moves, then a small tremor."""
    r = np.random.default_rng(seed)
    x = np.linspace(0, 1, W)
    big = np.interp(x, np.linspace(0, 1, points), r.uniform(-1, 1, points))
    kernel = np.hanning(W // points // 2 * 2 + 1)
    big = np.convolve(np.pad(big, len(kernel) // 2, mode="edge"), kernel / kernel.sum(), "valid")[:W]
    small = np.interp(x, np.linspace(0, 1, 140), r.normal(0, 1, 140))
    return big + small * rough


class Print:
    def __init__(self, paper):
        self.px = np.tile(rgb(paper), (H, W, 1))

    def ink(self, mask, colour, shade=None, density=None):
        """Lay one flat ink, then a second one through a grain screen."""
        m = np.clip(mask, 0, 1)[..., None]
        base = np.tile(rgb(colour), (H, W, 1))
        if shade is not None:
            base = np.where((GRAIN < density)[..., None], rgb(shade), base)
        self.px = self.px * (1 - m) + base * m

    def below(self, line):
        return np.clip(YY - line[None, :] + 0.5, 0, 1)

    def shape(self, draw_fn, scale=2):
        im = Image.new("L", (W * scale, H * scale), 0)
        draw_fn(ImageDraw.Draw(im), scale)
        return np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255

    def save(self, name):
        px = self.px + (GRAIN - 0.5)[..., None] * 5
        im = Image.fromarray(np.clip(px, 0, 255).astype("uint8"))
        d = f"{OUT}/{name}/contents/images"
        os.makedirs(d, exist_ok=True)
        im.save(f"{d}/{W}x{H}.jpg", quality=90)
        im.resize((500, 312), Image.LANCZOS).save(f"{OUT}/{name}/contents/screenshot.jpg", quality=88)
        title = name.replace("Tern", "")
        with open(f"{OUT}/{name}/metadata.json", "w") as f:
            f.write('{"KPlugin":{"Id":"%s","Name":"%s","License":"CC0-1.0"}}' % (name, title))


def tern(d, s, x, y, size, lean, fill, which="all"):
    """One bird. Long bent wings, forked tail."""
    c, n = np.cos(lean), np.sin(lean)

    def at(points):
        return [((x + (px * c - py * n) * size) * s, (y + (px * n + py * c) * size) * s) for px, py in points]

    d.polygon(
        at(
            [
                (-0.10, 0),
                (-0.34, -0.34),
                (-0.78, -0.50),
                (-1.25, -0.36),
                (-0.80, -0.38),
                (-0.42, -0.16),
                (-0.16, 0.10),
            ]
        ),
        fill=fill,
    )
    d.polygon(
        at(
            [
                (0.02, 0),
                (0.20, -0.42),
                (0.62, -0.66),
                (1.16, -0.62),
                (0.68, -0.50),
                (0.36, -0.20),
                (0.14, 0.10),
            ]
        ),
        fill=fill,
    )
    d.polygon(
        at(
            [
                (0.42, 0.10),
                (0.26, 0.02),
                (0, 0.02),
                (-0.30, 0.12),
                (-0.66, 0.16),
                (-0.44, 0.20),
                (-0.70, 0.30),
                (-0.24, 0.22),
                (0.10, 0.19),
                (0.30, 0.16),
            ]
        ),
        fill=fill,
    )


def bay(name, c, night=False):
    p = Print(c["sky"])
    v, u = YY / H, XX / W
    p.ink(np.ones((H, W)), c["sky"], c["sky2"], np.clip(0.95 - v * 2.1, 0, 0.9))

    sx, sy, sr = 0.335, 0.30, 150
    dist = np.hypot(XX - sx * W, YY - sy * H)
    p.ink(
        np.clip(sr - dist + 0.5, 0, 1), c["sun"], c["sun2"], np.clip((YY - sy * H) / (sr * 2) + 0.15, 0, 0.6)
    )
    if night:
        bite = np.hypot(XX - (sx + 0.021) * W, YY - (sy - 0.022) * H)
        p.ink(
            np.clip(sr * 0.93 - bite + 0.5, 0, 1) * np.clip(sr - dist + 0.5, 0, 1),
            c["sky"],
            c["sky2"],
            np.clip(0.95 - v * 2.1, 0, 0.9),
        )
        stars = p.shape(
            lambda d, s: [
                d.ellipse([a * s, b * s, (a + k) * s, (b + k) * s], fill=255)
                for a, b, k in zip(
                    rng.integers(0, W, 210),
                    (rng.random(210) ** 1.5 * H * 0.5).astype(int),
                    rng.choice([2, 2, 3, 4], 210),
                )
            ]
        )
        p.ink(stars, c["bird"])

    horizon = 0.565 * H
    far = horizon - 40 - 62 * (wobble(3, 0.03, 7) + 0.3)
    # the headland sinks into the sea a little past the middle
    far += 70 * np.clip((np.arange(W) / W - 0.40) / 0.13, 0, 1) ** 1.6
    p.ink(p.below(far) * (YY < horizon + 2), c["far"], c["far2"], np.clip((YY - far[None, :]) / 130, 0, 0.55))

    sea = np.full(W, horizon) + wobble(5, 0.2, 5)
    p.ink(p.below(sea), c["sea"], c["sea2"], np.clip((v - 0.56) * 1.9, 0, 0.8))

    def glints(d, s):
        r = np.random.default_rng(12)
        for _ in range(210):
            t = r.random() ** 1.5
            y = horizon + 8 + t * 430
            spread = 90 + t * 620
            x = sx * W + r.normal(0, 1) * spread
            l = 14 + t * 105 * r.random()
            d.line(
                [(x * s, y * s), ((x + l) * s, (y + r.uniform(-1, 1)) * s)],
                fill=255,
                width=int((2 + t * 4) * s),
            )

    p.ink(p.shape(glints), c["glint"])

    # cliffs on the right, lit from the left
    top = np.full(W, 2 * H, float)
    x0 = int(0.575 * W)
    run = np.linspace(0, 1, W - x0)
    top[x0:] = horizon - 40 - 330 * np.minimum(1, run * 2.3) ** 0.55 + 26 * wobble(8, 0.18, 11)[x0:]
    edge = (
        x0
        + 70 * np.sin(np.linspace(0, 5, H))
        + 16
        * np.interp(
            np.arange(H),
            np.arange(0, H + 40, 40),
            (
                np.random.default_rng(4).normal(0, 1, H // 40 + 1)[: len(np.arange(0, H + 40, 40))]
                if H // 40 + 1 >= len(np.arange(0, H + 40, 40))
                else np.resize(np.random.default_rng(4).normal(0, 1, 30), len(np.arange(0, H + 40, 40)))
            ),
        )
    )
    foot = horizon + 150 + 120 * np.clip((XX - x0) / (W - x0), 0, 1)
    face = p.below(top) * np.clip(XX - edge[:, None] + 0.5, 0, 1) * np.clip(foot - YY, 0, 1)
    strata = 0.5 + 0.5 * np.sin((YY + 26 * np.sin(XX / 210)) / 15)
    p.ink(
        face,
        c["cliff"],
        c["cliff2"],
        np.clip(0.10 + 0.34 * strata + 0.5 * (XX - x0) / (W - x0) - 0.1, 0, 0.85),
    )
    turf = top + 34 + 9 * wobble(21, 0.9, 30)
    p.ink(
        p.below(top) * np.clip(turf[None, :] - YY, 0, 1) * np.clip(XX - edge[:, None] + 0.5, 0, 1),
        c["turf"],
        c["turf2"],
        np.clip((YY - top[None, :]) / 60, 0, 0.6),
    )

    # lighthouse
    lx = int(0.80 * W)
    ly = top[lx] + 12

    def tower(d, s, part):
        body = [(lx - 24, ly), (lx - 15, ly - 190), (lx + 15, ly - 190), (lx + 24, ly)]
        if part == "body":
            d.polygon([(a * s, b * s) for a, b in body], fill=255)
        if part == "bands":
            for k in (0, 2):
                y1, y2 = ly - 30 - k * 42, ly - 72 - k * 42
                w1, w2 = 24 - (ly - y1) * 9 / 190, 24 - (ly - y2) * 9 / 190
                d.polygon(
                    [(a * s, b * s) for a, b in ((lx - w1, y1), (lx - w2, y2), (lx + w2, y2), (lx + w1, y1))],
                    fill=255,
                )
            d.rectangle([(lx - 20) * s, (ly - 197) * s, (lx + 20) * s, (ly - 189) * s], fill=255)
            d.polygon(
                [(a * s, b * s) for a, b in ((lx - 17, ly - 222), (lx, ly - 246), (lx + 17, ly - 222))],
                fill=255,
            )
        if part == "lamp":
            d.rectangle([(lx - 11) * s, (ly - 222) * s, (lx + 11) * s, (ly - 197) * s], fill=255)
        if part == "beam":
            d.polygon(
                [(a * s, b * s) for a, b in ((lx - 8, ly - 210), (0, ly - 560), (0, ly - 300))], fill=255
            )

    if night:
        beam = p.shape(lambda d, s: tower(d, s, "beam"))
        p.ink(beam * (GRAIN < np.clip(0.62 - (lx - XX) / W * 0.75, 0, 1)), c["lamp"])
    p.ink(
        p.shape(lambda d, s: tower(d, s, "body")),
        c["tower"],
        c["tower2"],
        np.clip((XX - lx + 6) / 34, 0, 0.7),
    )
    p.ink(p.shape(lambda d, s: tower(d, s, "bands")), c["red"])
    p.ink(p.shape(lambda d, s: tower(d, s, "lamp")), c["lamp"])

    # foam, beach, dune
    beach = 0.80 * H + 46 * wobble(31, 0.05, 6)
    beach -= np.linspace(-30, 130, W)
    p.ink(p.below(beach - 26 + 9 * wobble(33, 0.5, 22)), c["foam"])
    p.ink(p.below(beach), c["wet"])
    p.ink(
        p.below(beach + 30 + 14 * wobble(36, 0.12, 14)),
        c["sand"],
        c["sand2"],
        np.clip((YY - beach[None, :]) / 520, 0, 0.6),
    )
    dune = (
        0.905 * H
        + 60 * wobble(44, 0.05, 6)
        + 120 * np.linspace(-0.25, 0.9, W) ** 2 * np.sign(np.linspace(-0.25, 0.9, W))
    )
    p.ink(p.below(dune), c["dune"], c["dune2"], np.clip((YY - dune[None, :]) / 210, 0, 0.75))

    def grass(d, s):
        r = np.random.default_rng(77)
        for tuft in [0.03, 0.07, 0.10, 0.17, 0.24, 0.44, 0.47, 0.53, 0.70]:
            for _ in range(34):
                x = tuft * W + r.normal(0, 34)
                if not 0 <= x < W:
                    continue
                y = dune[int(x)] + 16
                h, lean = r.uniform(34, 128), r.normal(0.32, 0.22)
                pts = [(x + lean * h * t**2, y - h * t) for t in np.linspace(0, 1, 7)]
                d.line([(a * s, b * s) for a, b in pts], fill=255, width=int(2.4 * s), joint="curve")

    p.ink(p.shape(grass), c["grass"])

    flock = [
        (0.455, 0.205, 74, -0.12),
        (0.515, 0.275, 50, 0.10),
        (0.405, 0.335, 38, -0.22),
        (0.56, 0.17, 34, 0.05),
        (0.60, 0.245, 26, -0.1),
        (0.20, 0.17, 30, 0.18),
    ]
    p.ink(p.shape(lambda d, s: [tern(d, s, a * W, b * H, k, l, 255) for a, b, k, l in flock]), c["bird"])
    p.save(name)


def ridges(name, sky, sky2, sun, layers, birds=None, stars=False, trees=False):
    p = Print(sky)
    v = YY / H
    p.ink(np.ones((H, W)), sky, sky2, np.clip(v * 1.55 - 0.1, 0, 0.95))
    if stars:
        p.ink(
            p.shape(
                lambda d, s: [
                    d.ellipse([a * s, b * s, (a + k) * s, (b + k) * s], fill=255)
                    for a, b, k in zip(
                        rng.integers(0, W, 320),
                        (rng.random(320) ** 1.4 * H * 0.55).astype(int),
                        rng.choice([2, 2, 3, 4], 320),
                    )
                ]
            ),
            "#efe6d2",
        )
    sx, sy, sr, sc, sc2 = sun
    d0 = np.hypot(XX - sx * W, YY - sy * H)
    p.ink(np.clip(sr - d0 + 0.5, 0, 1), sc, sc2, np.clip((YY - sy * H) / sr * 0.5 + 0.35, 0, 0.7))
    for i, (seed, base, amp, colour, shade) in enumerate(layers):
        line = base * H + amp * H * wobble(seed, 0.035 + 0.02 * i, 8 + i * 2)
        if trees and i >= len(layers) - 2:
            r = np.random.default_rng(seed)
            for x in np.sort(r.integers(0, W, 120 + 40 * i)):
                h, w = r.uniform(30, 92) * (1 + 0.5 * (i - 2)), r.uniform(7, 13) * (1 + 0.4 * (i - 2))
                a, b = max(0, int(x - w)), min(W, int(x + w))
                line[a:b] = np.minimum(
                    line[a:b],
                    base * H
                    + amp * H * wobble(seed, 0, 8 + i * 2)[a:b]
                    - h * (1 - np.abs(np.arange(a, b) - x) / w),
                )
        p.ink(p.below(line), colour, shade, np.clip((YY - line[None, :]) / (H * 0.24), 0, 0.78))
    if birds:
        p.ink(
            p.shape(lambda d, s: [tern(d, s, a * W, b * H, k, l, 255) for a, b, k, l in birds[1]]), birds[0]
        )
    p.save(name)


def fog():
    """Nearly nothing: pale water, one boat."""
    p = Print("#ece8de")
    v = YY / H
    p.ink(np.ones((H, W)), "#ece8de", "#d9dcd6", np.clip(1 - abs(v - 0.60) * 3.4, 0, 0.9))
    line = np.full(W, 0.60 * H) + wobble(3, 0.15, 5)
    p.ink(p.below(line), "#cbd5d3", "#b3c3c3", np.clip((v - 0.60) * 2.0, 0, 0.85))
    x, y = 0.665 * W, 0.655 * H
    p.ink(
        p.shape(
            lambda d, s: d.polygon(
                [
                    (a * s, b * s)
                    for a, b in ((x - 88, y - 20), (x + 92, y - 26), (x + 62, y + 16), (x - 62, y + 16))
                ],
                fill=255,
            )
        ),
        "#2c4a55",
    )
    p.ink(
        p.shape(
            lambda d, s: d.polygon(
                [(a * s, b * s) for a, b in ((x - 4, y - 236), (x - 2, y - 34), (x - 74, y - 34))], fill=255
            )
        ),
        "#f6f2e8",
    )
    p.ink(
        p.shape(
            lambda d, s: d.polygon(
                [(a * s, b * s) for a, b in ((x + 6, y - 206), (x + 4, y - 36), (x + 72, y - 40))], fill=255
            )
        ),
        "#c6523b",
    )
    p.ink(
        p.shape(
            lambda d, s: [
                d.line([((x + a) * s, (y + b) * s), ((x + a + l) * s, (y + b) * s)], fill=255, width=4 * s)
                for a, b, l in ((-70, 34, 120), (-30, 52, 90), (-52, 72, 56), (10, 90, 44))
            ]
        ),
        "#2c4a55",
    )
    p.ink(p.shape(lambda d, s: tern(d, s, 0.55 * W, 0.36 * H, 46, -0.1, 255)), "#55707a")
    p.save("TernMist")


def flow(name, deep, mid, glow, light):
    """Silk in blue light: the desktop picture every new computer had around 2002."""
    u, v = XX / W, YY / H
    deep, mid, glow = (np.array(rgb(c)) for c in (deep, mid, glow))
    fall = np.clip(1.15 - np.hypot((u - 0.62) * 1.1, (v - 0.34) * 1.5), 0, 1)[..., None] ** 1.4
    img = deep + (mid - deep) * np.clip(fall * 1.5, 0, 1) + (glow - mid) * np.clip(fall - 0.45, 0, 1) * 1.25

    # sheets of silk, each lit along its upper fold and fading out below
    for k in range(5):
        a = k / 4
        fold = 0.30 + 0.17 * k + 0.13 * np.sin(u * (2.3 + 0.35 * k) + 1.9 * k) + 0.05 * np.sin(u * 6.1 - k) - 0.20 * (u - 0.5)
        d = v - fold
        body = np.exp(-np.clip(d, 0, None) * (5.5 + 2 * a)) * (1 / (1 + np.exp(-d * 420)))
        img += (glow - img) * (body * (0.34 - 0.04 * k))[..., None]
        edge = np.exp(-((d / 0.0022) ** 2)) * 0.55 + np.exp(-((d / 0.012) ** 2)) * 0.28
        img += (255 - img) * (edge * light * (0.45 + 0.55 * np.sin(u * 3.0 + k) ** 2))[..., None]
        # fine threads running alongside the fold
        for n in range(1, 9):
            t = d - 0.011 * n * (1 + 0.5 * np.sin(u * 2.2 + k))
            img += (255 - img) * (np.exp(-((t / 0.0011) ** 2)) * light * 0.20 * (1 - n / 9))[..., None]

    # a soft lens of light where the folds meet
    flare = np.exp(-(((u - 0.66) / 0.20) ** 2 + ((v - 0.30) / 0.16) ** 2))
    img += (255 - img) * (flare * 0.38 * light)[..., None]
    picture = Print("#ffffff")
    picture.px = np.clip(img, 0, 255)
    picture.save(name)


DAY = dict(
    sky="#f0e6d3",
    sky2="#c9dad8",
    sun="#e07a52",
    sun2="#d4603f",
    far="#94b2b4",
    far2="#7a9ea4",
    sea="#4f8c9a",
    sea2="#2f6b7d",
    glint="#f3e4cb",
    cliff="#ecdfc6",
    cliff2="#cda888",
    turf="#8a9a5b",
    turf2="#66793f",
    tower="#f7f1e4",
    tower2="#d5cbb9",
    red="#c6452f",
    lamp="#f6d58c",
    foam="#f8f2e6",
    wet="#c9a87f",
    sand="#e4c795",
    sand2="#cfa76d",
    dune="#b98a55",
    dune2="#8f6437",
    grass="#4f5d33",
    bird="#fdfaf2",
)
NIGHT = dict(
    sky="#122833",
    sky2="#0b1b25",
    sun="#f0e2bd",
    sun2="#d9c48f",
    far="#1f4150",
    far2="#183543",
    sea="#183f4f",
    sea2="#0e2a38",
    glint="#6f9aa0",
    cliff="#3a4a4c",
    cliff2="#243338",
    turf="#2c4038",
    turf2="#1e2f2b",
    tower="#a9aea3",
    tower2="#6c7674",
    red="#8e3a2e",
    lamp="#ffdf94",
    foam="#5f8288",
    wet="#2b3a3e",
    sand="#3b4645",
    sand2="#2c3839",
    dune="#1f2a2c",
    dune2="#141d20",
    grass="#0d1517",
    bird="#dfe6dd",
)
bay("TernDay", DAY)
bay("TernNight", NIGHT, night=True)
ridges(
    "TernDusk",
    "#e9a06c",
    "#f2cf9b",
    (0.62, 0.47, 175, "#f7ead0", "#f4c98d"),
    [
        (3, 0.60, 0.05, "#cf7a5c", "#b9604c"),
        (5, 0.68, 0.06, "#a04f48", "#85403f"),
        (9, 0.77, 0.06, "#6c3540", "#552b37"),
        (14, 0.90, 0.05, "#3a2230", "#2a1824"),
    ],
    birds=(
        "#3a2230",
        [(0.30, 0.30, 60, -0.15), (0.36, 0.25, 40, 0.08), (0.25, 0.38, 32, -0.05), (0.41, 0.33, 28, 0.12)],
    ),
)
ridges(
    "TernMidnight",
    "#16302f",
    "#33564f",
    (0.28, 0.25, 92, "#efe6d2", "#d8cba8"),
    [
        (4, 0.58, 0.05, "#2b4f4a", "#23433f"),
        (6, 0.67, 0.055, "#203f3b", "#193431"),
        (11, 0.78, 0.05, "#152e2c", "#0f2423"),
        (17, 0.90, 0.05, "#0b1b1b", "#071313"),
    ],
    stars=True,
    trees=True,
)
fog()
flow("TernFlow", "#0b3f86", "#2b7fce", "#a8dcf7", 1.0)
flow("TernDeep", "#030914", "#0c2c5c", "#2f78b8", 0.62)
