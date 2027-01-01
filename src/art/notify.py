#!/usr/bin/env python3
"""Points the desktop's events at our own chimes. Usage: notify.py <knotifications5> <etc/xdg>

Writes small override files, so updates to the desktop never undo them.
"""
import configparser
import glob
import os
import sys

OURS = '/usr/share/sounds/tern/stereo/'
# a word in the stock sound's name -> our chime
PICK = [
    ('Trash', 'trash-empty'),
    ('Log-In', 'desktop-login'),
    ('Log-Out', 'desktop-logout'),
    ('Question', 'dialog-question'),
    ('Warning', 'dialog-warning'),
    ('Error', 'dialog-error'),
    ('Negative', 'power-unplug'),
    ('Positive', 'power-plug'),
    ('Message', 'message'),
    ('', 'message'),
]


def main():
    stock, target = sys.argv[1:]
    for path in glob.glob(stock + '/*.notifyrc'):
        conf = configparser.RawConfigParser(strict=False)
        conf.optionxform = str
        conf.read(path)
        lines = []
        for section in conf.sections():
            sound = conf.get(section, 'Sound', fallback='')
            if section.startswith('Event/') and sound.startswith('Oxygen'):
                ours = next(name for word, name in PICK if word in sound)
                lines += [f'[{section}]', f'Sound={OURS}{ours}.oga', '']
        mine = os.path.join(target, os.path.basename(path))
        if lines and not os.path.exists(mine):
            with open(mine, 'w') as f:
                f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
