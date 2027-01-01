"""The screen savers on offer, all from the xscreensaver collection."""

FOLDER = '/usr/libexec/xscreensaver'
SIMPLE = 'rocks'

# name: (title, needs 3D graphics, extra options)
HACKS = {
    'flurry': ('Flurry', True, []),
    'pipes': ('3D Pipes', True, []),
    'flyingtoasters': ('Flying Toasters', True, []),
    'starwars': ('Scrolling Text', True, ['-program', 'cat /usr/share/common-licenses/GPL-3']),
    'atlantis': ('Aquarium', True, []),
    'gltext': ('3D Text', True, ['-text', 'Tern']),
    'lavalite': ('Lava Lamp', True, []),
    'glmatrix': ('Green Code', True, []),
    'maze3d': ('3D Maze', True, []),
    'moebius': ('Ants', True, []),
    'galaxy': ('Galaxies', False, []),
    'rocks': ('Star Field', False, []),
    'qix': ('Mystery Lines', False, []),
    'deco': ('Blocks', False, []),
    'pong': ('Pong', False, []),
    'fireworkx': ('Fireworks', False, []),
    'bsod': ('Crash Screens', False, []),
}


def available():
    import os

    return {k: v for k, v in HACKS.items() if os.path.exists(f'{FOLDER}/{k}')}


def command(name):
    return [f'{FOLDER}/{name}', *HACKS[name][2]]
