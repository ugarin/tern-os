#!/usr/bin/env python3
"""Draws every system sound from sine waves. Usage: sounds.py <output folder>

The result is a freedesktop sound theme: a start-up chord, and short clicks,
chimes and thuds for the rest.
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100


def note(freq, length, attack=0.006, decay=4.0, partials=((1, 1.0), (2, 0.35), (3, 0.12), (4.2, 0.05))):
    """One struck-glass note: a few partials, the high ones dying first."""
    t = np.arange(int(RATE * length)) / RATE
    tone = sum(g * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * decay * (0.6 + 0.5 * k)) for k, g in partials)
    return tone * np.clip(t / attack, 0, 1)


def pad(freq, length, swell=0.5):
    """A soft string-like bed under the start-up chord."""
    t = np.arange(int(RATE * length)) / RATE
    tone = sum(np.sin(2 * np.pi * freq * d * t + d) for d in (0.997, 1.0, 1.003)) / 3
    tone += 0.3 * sum(np.sin(2 * np.pi * freq * 2 * d * t) for d in (0.998, 1.002)) / 2
    return tone * np.clip(t / swell, 0, 1) * np.clip((length - t) / (length * 0.6), 0, 1) ** 1.5


def mix(*layers):
    """layers: (start in seconds, volume, samples)"""
    out = np.zeros(max(int(s * RATE) + len(x) for s, _, x in layers))
    for start, gain, x in layers:
        i = int(start * RATE)
        out[i : i + len(x)] += gain * x
    return out


def room(x, wet=0.25):
    """A little hall, from a handful of echoes."""
    out = np.concatenate([x, np.zeros(int(RATE * 0.5))])
    dry = out.copy()
    for delay, gain in ((0.031, 0.5), (0.047, 0.42), (0.071, 0.34), (0.113, 0.26), (0.171, 0.18), (0.263, 0.1)):
        d = int(delay * RATE)
        out[d:] += wet * gain * dry[:-d]
    return out


def noise(length, decay, low):
    """Filtered noise, for paper and clicks."""
    rng = np.random.default_rng(4)
    t = np.arange(int(RATE * length)) / RATE
    x = rng.normal(size=len(t))
    return np.convolve(x, np.ones(low) / low, 'same') * np.exp(-t * decay)


C4, D4, E4, G4, A4 = 261.63, 293.66, 329.63, 392.0, 440.0


def sounds():
    start = mix(
        (0.0, 0.34, pad(C4 / 2, 3.6)),
        (0.0, 0.22, pad(G4 / 2, 3.6)),
        (0.1, 0.16, pad(E4, 3.3)),
        *((0.18 + i * 0.13, 0.30, note(f, 2.4, decay=1.5)) for i, f in enumerate((G4, C4 * 2, E4 * 2, G4 * 2))),
        (0.84, 0.26, note(C4 * 4, 2.2, decay=1.6)),
    )
    stop = mix(
        (0.0, 0.3, pad(C4 / 2, 2.0, 0.1)),
        *((i * 0.15, 0.3, note(f, 1.6, decay=2)) for i, f in enumerate((G4 * 2, E4 * 2, C4 * 2, G4))),
    )
    paper = noise(0.34, 9, 3) * (0.6 + 0.4 * np.sin(np.linspace(0, 60, int(RATE * 0.34))))
    return {
        'desktop-login service-login': room(start, 0.35),
        'desktop-logout service-logout': room(stop, 0.3),
        'message message-new-instant dialog-information': room(
            mix((0, 0.5, note(E4 * 2, 0.7)), (0.11, 0.5, note(A4 * 2, 0.9)))
        ),
        'dialog-question': room(mix((0, 0.5, note(G4, 0.6)), (0.13, 0.5, note(C4 * 2, 0.8)))),
        'dialog-warning': room(mix((0, 0.6, note(A4, 0.6)), (0.15, 0.55, note(E4, 0.9)))),
        'dialog-error bell': room(mix((0, 0.9, note(110, 0.5, decay=6)), (0, 0.4, note(164.8, 0.5, decay=6)))),
        'complete audio-volume-change': room(mix((0, 0.45, note(C4 * 2, 0.35, decay=9))), 0.15),
        'trash-empty': mix((0, 0.9, paper), (0.10, 0.7, paper[::-1] * 0.6), (0.24, 0.5, note(90, 0.2, decay=20))),
        'device-added': room(mix((0, 0.45, note(C4, 0.35)), (0.12, 0.5, note(G4, 0.6)))),
        'device-removed': room(mix((0, 0.45, note(G4, 0.35)), (0.12, 0.5, note(C4, 0.6)))),
        'power-plug': room(mix((0, 0.4, note(E4, 0.4)), (0.09, 0.45, note(E4 * 2, 0.7)))),
        'power-unplug': room(mix((0, 0.4, note(E4 * 2, 0.4)), (0.09, 0.45, note(E4, 0.7)))),
        'battery-low': room(mix(*((i * 0.22, 0.5, note(D4 * 2, 0.4, decay=7)) for i in range(3)))),
        'camera-shutter screen-capture': mix((0, 1.0, noise(0.05, 70, 2)), (0.07, 0.8, noise(0.07, 50, 4))),
    }


def main():
    out = sys.argv[1]
    os.makedirs(out + '/stereo', exist_ok=True)
    with open(out + '/index.theme', 'w') as f:
        f.write('[Sound Theme]\nName=Tern\nComment=Chimes for Tern OS\nInherits=freedesktop\nDirectories=stereo\n\n')
        f.write('[stereo]\nOutputProfile=stereo\n')
    for names, x in sounds().items():
        x = np.tanh(x * 1.1)
        x = x / max(1e-9, np.abs(x).max()) * 0.72
        x[-400:] *= np.linspace(1, 0, 400)
        first, *others = names.split()
        late = np.concatenate([np.zeros(160), x[:-160]])  # a hair of width between the ears
        pcm = (np.stack([x, 0.85 * x + 0.15 * late], 1) * 32767).astype('<i2')
        raw = f'{out}/stereo/{first}.wav'
        with wave.open(raw, 'wb') as f:
            f.setparams((2, 2, RATE, 0, 'NONE', ''))
            f.writeframes(pcm.tobytes())
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', raw, '-c:a', 'libvorbis', '-q:a', '5', raw[:-3] + 'oga'], check=True)
        os.unlink(raw)
        for other in others:
            link = f'{out}/stereo/{other}.oga'
            if os.path.lexists(link):
                os.unlink(link)
            os.symlink(first + '.oga', link)


if __name__ == '__main__':
    main()
