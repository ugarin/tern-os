"""Sound, screens, brightness, Bluetooth, mouse, keyboard and power."""

import glob
import json
import os
import re
import signal
import subprocess

from ternlib import kread, kwrite, load, run, save, spawn

RUNTIME = os.environ.get('XDG_RUNTIME_DIR', '/tmp')


def good(message='', **extra):
    return {'ok': True, 'msg': message, **extra}


def bad(message):
    return {'ok': False, 'msg': message}


# -- sound -----------------------------------------------------------------
def pactl(*args):
    code, out, err = run(['pactl', '-f', 'json', *args], 6)
    try:
        return json.loads(out) if code == 0 else []
    except ValueError:
        return []


def percent(volume):
    """pactl reports one value per channel; show the loudest."""
    levels = [int(ch['value_percent'].rstrip('%')) for ch in volume.values() if 'value_percent' in ch]
    return max(levels, default=0)


def sound():
    server = pactl('info') or {}

    def device(d, default):
        props = d.get('properties', {})
        return {
            'id': d['name'],
            'name': props.get('node.nick') or d.get('description') or d['name'],
            'vol': percent(d.get('volume', {})),
            'mute': bool(d.get('mute')),
            'on': d['name'] == default,
        }

    outputs = [device(d, server.get('default_sink_name')) for d in pactl('list', 'sinks')]
    inputs = [
        device(d, server.get('default_source_name'))
        for d in pactl('list', 'sources')
        if not d['name'].endswith('.monitor')
    ]
    apps = []
    for stream in pactl('list', 'sink-inputs'):
        props = stream.get('properties', {})
        if props.get('media.role') == 'event':
            continue
        apps.append(
            {
                'id': str(stream['index']),
                'name': props.get('application.name', 'An app'),
                'icon': props.get('application.icon_name', '') or 'tern-sound',
                'vol': percent(stream.get('volume', {})),
                'mute': bool(stream.get('mute')),
            }
        )
    return {
        'outputs': outputs,
        'inputs': inputs,
        'apps': apps,
        'ok': bool(server),
        'boost': kread('plasmaparc', 'General', 'VolumeOverdrive', 'false') == 'true',
        'startup': kread('ternrc', 'Sound', 'Startup', 'true') == 'true',
        'effects': kread('kdeglobals', 'Sounds', 'Enable', 'true') == 'true',
    }


SOUND_KINDS = {'output': 'sink', 'input': 'source', 'app': 'sink-input'}


def sound_volume(kind, target, level):
    run(['pactl', f'set-{SOUND_KINDS[kind]}-volume', target, f'{max(0, min(150, int(level)))}%'], 5)
    run(['pactl', f'set-{SOUND_KINDS[kind]}-mute', target, '0'], 5)


def sound_mute(kind, target, on):
    run(['pactl', f'set-{SOUND_KINDS[kind]}-mute', target, '1' if on else '0'], 5)


def sound_default(kind, target):
    run(['pactl', f'set-default-{SOUND_KINDS[kind]}', target], 5)


def sound_test():
    spawn(['paplay', '/usr/share/sounds/tern/stereo/desktop-login.oga'])


# -- brightness ------------------------------------------------------------
# Three ways, best one first: the laptop panel, the monitor itself over its
# cable, and darkening the picture when the hardware offers nothing.
POWERDEVIL = [
    'qdbus',
    'org.kde.Solid.PowerManagement',
    '/org/kde/Solid/PowerManagement/Actions/BrightnessControl',
]
DIM = f'{RUNTIME}/tern-dim'
DDC = f'{RUNTIME}/tern-ddc.json'


def monitors():
    """Displays that take brightness commands. Asking is slow, so once per session."""
    try:
        with open(DDC) as f:
            return json.load(f)
    except (OSError, ValueError):
        pass
    found = []
    if glob.glob('/dev/i2c-*'):
        out = run(['ddcutil', 'detect', '--brief'], 20)[1]
        for bus in re.findall(r'^Display \d+\s+I2C bus:\s+/dev/i2c-(\d+)', out, re.M):
            if re.search(
                r'^VCP 10 C \d+ \d+', run(['ddcutil', '--bus', bus, '--brief', 'getvcp', '10'], 8)[1], re.M
            ):
                found.append(bus)
    with open(DDC, 'w') as f:
        json.dump(found, f)
    return found


def brightness():
    now, top = run(POWERDEVIL + ['brightness'], 5)[1], run(POWERDEVIL + ['brightnessMax'], 5)[1]
    if glob.glob('/sys/class/backlight/*') and now.isdigit() and top.isdigit() and int(top) > 0:
        return {'level': round(int(now) * 100 / int(top)), 'how': 'panel'}
    for bus in monitors():
        m = re.search(
            r'VCP 10 C (\d+) (\d+)', run(['ddcutil', '--bus', bus, '--brief', 'getvcp', '10'], 8)[1]
        )
        if m and int(m[2]):
            return {'level': round(int(m[1]) * 100 / int(m[2])), 'how': 'monitor'}
    try:
        with open(DIM) as f:
            return {'level': int(f.read()), 'how': 'picture'}
    except (OSError, ValueError):
        return {'level': 100, 'how': 'picture'}


def set_brightness(level, how=None):
    level = max(1, min(100, int(level)))
    how = how or brightness()['how']
    if how == 'panel':
        top = run(POWERDEVIL + ['brightnessMax'], 5)[1]
        if top.isdigit():
            run(POWERDEVIL + ['setBrightnessSilent', str(max(1, int(top) * level // 100))], 5)
    elif how == 'monitor':
        for bus in monitors():
            run(['ddcutil', '--bus', bus, '--noverify', 'setvcp', '10', str(level)], 8)
    else:
        with open(DIM + '.new', 'w') as f:
            f.write(str(max(20, level)))
        os.replace(DIM + '.new', DIM)
        if level < 100 and run(['pgrep', '-u', str(os.getuid()), '-f', '/usr/bin/tern-dim'], 5)[0]:
            spawn(['tern-dim'])


# -- screens ---------------------------------------------------------------
def screens():
    code, out, err = run(['kscreen-doctor', '--json'], 15)
    try:
        config = json.loads(out[out.index('{') :])
    except ValueError:
        return []
    rows = []
    for o in config.get('outputs', []):
        if not o.get('connected'):
            continue
        modes, seen = [], set()
        for m in sorted(
            o.get('modes', []),
            key=lambda m: (-m['size']['width'], -m['size']['height'], -(m.get('refreshRate') or 0)),
        ):
            label = f"{m['size']['width']} × {m['size']['height']}"
            rate = round(m.get('refreshRate') or 60)
            if (label, rate) not in seen:
                seen.add((label, rate))
                modes.append({'id': str(m['id']), 'size': label, 'rate': rate})
        rows.append(
            {
                'name': o['name'],
                'on': o['enabled'],
                'primary': bool(o.get('primary') or o.get('priority') == 1),
                'mode': str(o.get('currentModeId', '')),
                'modes': modes,
                'turn': o.get('rotation', 1),
                'laptop': o.get('type') == 7 or o['name'].lower().startswith(('edp', 'lvds')),
            }
        )
    return rows


TURNS = {1: 'none', 2: 'left', 4: 'inverted', 8: 'right'}


def set_screen(name, key, value):
    if not re.fullmatch(r'[\w.-]+', name):
        return bad('Unknown screen.')
    if key == 'mode' and re.fullmatch(r'[\w.@x-]+', value):
        change = f'output.{name}.mode.{value}'
    elif key == 'turn' and int(value) in TURNS:
        change = f'output.{name}.rotation.{TURNS[int(value)]}'
    elif key == 'on' and value in ('enable', 'disable'):
        if value == 'disable' and sum(s['on'] for s in screens()) < 2:
            return bad('This is the only screen, so it has to stay on.')
        change = f'output.{name}.{value}'
    elif key == 'primary':
        change = f'output.{name}.primary'
    else:
        return bad('Unknown setting.')
    code, out, err = run(['kscreen-doctor', change], 20)
    return good('Screen changed') if code == 0 else bad('The screen did not accept that.')


def interface_scale():
    return float(kread('kdeglobals', 'KScreen', 'ScaleFactor', '1') or 1)


def set_interface_scale(factor):
    factor = max(1.0, min(3.0, float(factor)))
    names = [s['name'] for s in screens()]
    kwrite('kdeglobals', 'KScreen', 'ScaleFactor', factor)
    kwrite('kdeglobals', 'KScreen', 'ScreenScaleFactors', ''.join(f'{n}={factor};' for n in names))
    kwrite('kcmfonts', 'General', 'forceFontDPI', int(96 * factor))
    return good('Sign out and back in to see the new size')


def night():
    return {
        'on': kread('kwinrc', 'NightColor', 'Active', 'false') == 'true',
        'warm': int(kread('kwinrc', 'NightColor', 'NightTemperature', '3800') or 3800),
        'auto': kread('kwinrc', 'NightColor', 'Mode', 'Constant') != 'Constant',
    }


def set_night(on, warm, auto):
    kwrite('kwinrc', 'NightColor', 'Active', bool(on))
    kwrite('kwinrc', 'NightColor', 'NightTemperature', max(1500, min(6000, int(warm))))
    # Times mode follows the clock: 20:00 to 07:00
    kwrite('kwinrc', 'NightColor', 'Mode', 'Times' if auto else 'Constant')
    kwrite('kwinrc', 'NightColor', 'EveningBeginFixed', '2000')
    kwrite('kwinrc', 'NightColor', 'MorningBeginFixed', '0700')
    run(['qdbus', 'org.kde.KWin', '/KWin', 'reconfigure'], 8)


# -- Bluetooth -------------------------------------------------------------
def bluetooth():
    if not os.path.isdir('/sys/class/bluetooth') or not os.listdir('/sys/class/bluetooth'):
        return {'card': False, 'on': False, 'devices': []}
    show = run(['bluetoothctl', 'show'], 6)[1]
    rows = []
    for line in run(['bluetoothctl', 'devices'], 6)[1].splitlines():
        m = re.match(r'Device ([0-9A-F:]{17}) (.+)', line)
        if not m:
            continue
        info = run(['bluetoothctl', 'info', m[1]], 5)[1]
        charge = re.search(r'Battery Percentage:.*\((\d+)\)', info)
        kind = re.search(r'Icon: (\S+)', info)
        rows.append(
            {
                'mac': m[1],
                'name': m[2],
                'paired': 'Paired: yes' in info,
                'on': 'Connected: yes' in info,
                'battery': int(charge[1]) if charge else -1,
                'kind': kind[1] if kind else '',
            }
        )
    rows = [r for r in rows if r['paired'] or not re.fullmatch(r'([0-9A-F]{2}-){5}[0-9A-F]{2}', r['name'])]
    return {
        'card': True,
        'on': 'Powered: yes' in show,
        'devices': sorted(rows, key=lambda r: (not r['on'], not r['paired'], r['name'].lower())),
    }


def bluetooth_power(on):
    run(['rfkill', 'unblock' if on else 'block', 'bluetooth'], 5)
    if on:
        run(['bluetoothctl', 'power', 'on'], 8)


def bluetooth_do(mac, action):
    if not re.fullmatch(r'[0-9A-F:]{17}', mac) or action not in ('connect', 'disconnect', 'remove', 'pair'):
        return bad('Unknown device.')
    if action == 'pair':
        # the pairing window shows the code that has to match on both sides
        spawn(['bluedevil-wizard'])
        return good()
    code, out, err = run(['bluetoothctl', action, mac], 30)
    words = {'connect': 'Connected', 'disconnect': 'Disconnected', 'remove': 'Removed'}
    if code or 'Failed' in out:
        return bad('The device did not answer. Make sure it is on and close by.')
    return good(words[action])


# -- mouse, touchpad, keyboard --------------------------------------------
POINTER = {'speed': 0.0, 'natural': False, 'left': False, 'flat': False}
PAD = {'speed': 0.2, 'natural': True, 'tap': True, 'typing': True}


def pointers():
    """[(xinput id, is touchpad)]"""
    rows = []
    for line in run(['xinput', 'list', '--id-only'], 5)[1].splitlines():
        props = run(['xinput', 'list-props', line.strip('∼ ')], 5)[1]
        if 'libinput Accel Speed' in props:
            rows.append((line.strip('∼ '), 'Tapping Enabled' in props))
    return rows


def input_settings():
    stored = load('input.json', {})
    return {
        'mouse': {**POINTER, **stored.get('mouse', {})},
        'pad': {**PAD, **stored.get('pad', {})},
        'hasPad': any(pad for _, pad in pointers()),
    }


def set_input(group, key, value):
    stored = load('input.json', {})
    stored.setdefault(group, {})[key] = value
    save('input.json', stored)
    apply_input()


def apply_input():
    conf = input_settings()
    bit = lambda v: '1' if v else '0'
    for device, pad in pointers():
        c = conf['pad' if pad else 'mouse']
        wanted = [
            ('libinput Accel Speed', str(c['speed'])),
            ('libinput Natural Scrolling Enabled', bit(c['natural'])),
        ]
        if pad:
            wanted += [
                ('libinput Tapping Enabled', bit(c['tap'])),
                ('libinput Disable While Typing Enabled', bit(c['typing'])),
            ]
        else:
            wanted += [('libinput Left Handed Enabled', bit(c['left']))]
        for name, value in wanted:
            run(['xinput', 'set-prop', device, name, value], 5)
        if not pad:
            run(
                [
                    'xinput',
                    'set-prop',
                    device,
                    'libinput Accel Profile Enabled',
                    *(['0,', '1'] if c['flat'] else ['1,', '0']),
                ],
                5,
            )


LAYOUTS = [
    ('us', '', 'English (US)'),
    ('gb', '', 'English (UK)'),
    ('rs', '', 'Serbian (Cyrillic)'),
    ('rs', 'latin', 'Serbian (Latin)'),
    ('hr', '', 'Croatian'),
    ('ba', '', 'Bosnian'),
    ('me', '', 'Montenegrin'),
    ('si', '', 'Slovenian'),
    ('mk', '', 'Macedonian'),
    ('de', '', 'German'),
    ('fr', '', 'French'),
    ('es', '', 'Spanish'),
    ('it', '', 'Italian'),
    ('pt', '', 'Portuguese'),
    ('br', '', 'Portuguese (Brazil)'),
    ('pl', '', 'Polish'),
    ('cz', '', 'Czech'),
    ('sk', '', 'Slovak'),
    ('hu', '', 'Hungarian'),
    ('ro', '', 'Romanian'),
    ('bg', '', 'Bulgarian'),
    ('gr', '', 'Greek'),
    ('tr', '', 'Turkish'),
    ('ru', '', 'Russian'),
    ('ua', '', 'Ukrainian'),
    ('se', '', 'Swedish'),
    ('no', '', 'Norwegian'),
    ('dk', '', 'Danish'),
    ('fi', '', 'Finnish'),
    ('nl', '', 'Dutch'),
    ('ara', '', 'Arabic'),
    ('il', '', 'Hebrew'),
]


def keyboard():
    names = kread('kxkbrc', 'Layout', 'LayoutList', '').split(',')
    variants = kread('kxkbrc', 'Layout', 'VariantList', '').split(',')
    if names == [''] or kread('kxkbrc', 'Layout', 'Use', 'false') != 'true':
        query = run(['setxkbmap', '-query'], 5)[1]
        names = (re.search(r'layout:\s+(\S+)', query) or [0, 'us'])[1].split(',')
        found = re.search(r'variant:\s+(\S+)', query)
        variants = found[1].split(',') if found else []
    variants += [''] * (len(names) - len(variants))
    return {
        'on': [f'{n}:{v}' for n, v in zip(names, variants)],
        'all': [{'id': f'{n}:{v}', 'name': label} for n, v, label in LAYOUTS],
        'delay': int(kread('kcminputrc', 'Keyboard', 'RepeatDelay', '500') or 500),
        'rate': float(kread('kcminputrc', 'Keyboard', 'RepeatRate', '25') or 25),
        'numlock': kread('kcminputrc', 'Keyboard', 'NumLock', '2') == '0',
    }


def set_layouts(ids):
    known = {f'{n}:{v}' for n, v, _ in LAYOUTS}
    ids = [i for i in ids if i in known or re.fullmatch(r'[a-z]{2,4}:[a-z_]*', i)][:4]
    if not ids:
        return bad('Keep at least one keyboard.')
    names, variants = zip(*(i.split(':') for i in ids))
    for key, value in (
        ('LayoutList', ','.join(names)),
        ('VariantList', ','.join(variants)),
        ('Use', True),
        ('Options', 'grp:win_space_toggle'),
        ('ResetOldOptions', True),
    ):
        kwrite('kxkbrc', 'Layout', key, value)
    run(['dbus-send', '--type=signal', '/Layouts', 'org.kde.keyboard.reloadConfig'], 5)
    run(
        [
            'setxkbmap',
            '-layout',
            ','.join(names),
            '-variant',
            ','.join(variants),
            '-option',
            '',
            '-option',
            'grp:win_space_toggle',
        ],
        5,
    )
    return good('Switch between keyboards with Windows + Space' if len(ids) > 1 else 'Keyboard changed')


def set_typing(delay, rate, numlock):
    delay, rate = max(150, min(1000, int(delay))), max(5, min(60, int(rate)))
    kwrite('kcminputrc', 'Keyboard', 'RepeatDelay', delay)
    kwrite('kcminputrc', 'Keyboard', 'RepeatRate', rate)
    kwrite('kcminputrc', 'Keyboard', 'NumLock', 0 if numlock else 2)
    run(['xset', 'r', 'rate', str(delay), str(rate)], 5)


# -- power -----------------------------------------------------------------
PROFILES = 'powermanagementprofilesrc'


def battery():
    for path in sorted(glob.glob('/sys/class/power_supply/BAT*')):

        def read(name):
            try:
                with open(f'{path}/{name}') as f:
                    return f.read().strip()
            except OSError:
                return ''

        full, design = (read('energy_full') or read('charge_full')), (
            read('energy_full_design') or read('charge_full_design')
        )
        now, rate = (read('energy_now') or read('charge_now')), (read('power_now') or read('current_now'))
        charging = read('status') == 'Charging'
        left = ''
        if now.isdigit() and rate.isdigit() and int(rate) > 0 and full.isdigit():
            hours = ((int(full) - int(now)) if charging else int(now)) / int(rate)
            left = f'{int(hours)} h {int(hours % 1 * 60):02d} min ' + ('until full' if charging else 'left')
        return {
            'level': int(read('capacity') or 0),
            'charging': charging,
            'left': left,
            'health': (
                round(int(full) * 100 / int(design))
                if full.isdigit() and design.isdigit() and int(design)
                else -1
            ),
        }
    return None


def power():
    def minutes(profile, group, key, scale):
        value = kread(PROFILES, [profile, group], key, '')
        return int(float(value) // scale) if value else 0

    return {
        'battery': battery(),
        'mode': run(['powerprofilesctl', 'get'], 5)[1] or 'balanced',
        'lid': os.path.isdir('/proc/acpi/button/lid') and bool(os.listdir('/proc/acpi/button/lid')),
        'acScreen': minutes('AC', 'DPMSControl', 'idleTime', 60),
        'acSleep': minutes('AC', 'SuspendSession', 'idleTime', 60000),
        'batScreen': minutes('Battery', 'DPMSControl', 'idleTime', 60),
        'batSleep': minutes('Battery', 'SuspendSession', 'idleTime', 60000),
    }


def set_idle(profile, what, minutes):
    """Screen off or sleep after so many minutes. 0 means never."""
    if profile not in ('AC', 'Battery'):
        return
    group, scale = ('DPMSControl', 60) if what == 'screen' else ('SuspendSession', 60000)
    if minutes:
        kwrite(PROFILES, [profile, group], 'idleTime', int(minutes) * scale)
        if what != 'screen':
            kwrite(PROFILES, [profile, group], 'suspendType', 1)
    else:
        run(
            [
                'kwriteconfig5',
                '--file',
                PROFILES,
                '--group',
                profile,
                '--group',
                group,
                '--key',
                'idleTime',
                '--delete',
            ],
            5,
        )
        run(
            [
                'kwriteconfig5',
                '--file',
                PROFILES,
                '--group',
                profile,
                '--group',
                group,
                '--key',
                'suspendType',
                '--delete',
            ],
            5,
        )
    if not kread(PROFILES, [profile], 'icon'):
        kwrite(PROFILES, [profile], 'icon', 'battery-charging' if profile == 'AC' else 'battery-060')
    run(
        [
            'qdbus',
            'org.kde.Solid.PowerManagement',
            '/org/kde/Solid/PowerManagement',
            'org.kde.Solid.PowerManagement.reparseConfiguration',
        ],
        8,
    )


def set_power_mode(mode):
    if mode in ('power-saver', 'balanced', 'performance'):
        code, out, err = run(['powerprofilesctl', 'set', mode], 8)
        return (
            good('Power mode changed')
            if code == 0
            else bad(
                'This PC has no fast mode.' if mode == 'performance' else 'This PC cannot switch power modes.'
            )
        )
    return bad('Unknown mode.')


# -- accessibility ---------------------------------------------------------
def access():
    alive = lambda name: run(['pgrep', '-u', str(os.getuid()), '-f', name], 5)[0] == 0
    return {
        'reader': alive('/usr/bin/orca'),
        'keys': alive('/usr/bin/onboard'),
        'zoom': kread('kwinrc', 'Plugins', 'zoomEnabled', 'true') == 'true',
        'sticky': kread('kaccessrc', 'Keyboard', 'StickyKeys', 'false') == 'true',
        'slow': kread('kaccessrc', 'Keyboard', 'SlowKeys', 'false') == 'true',
        'flash': kread('kaccessrc', 'Bell', 'VisibleBell', 'false') == 'true',
        'calm': kread('kdeglobals', 'KDE', 'AnimationDurationFactor', '1') == '0',
        'cursor': int(kread('kcminputrc', 'Mouse', 'cursorSize', '24') or 24),
        'text': int(kread('kcmfonts', 'General', 'forceFontDPI', '0') or 0),
    }


AUTOSTART = os.path.expanduser('~/.config/autostart')


def helper(name, command, on):
    """Start or stop an assistive app, now and at every sign-in."""
    entry = f'{AUTOSTART}/tern-{name}.desktop'
    if on:
        os.makedirs(AUTOSTART, exist_ok=True)
        with open(entry, 'w') as f:
            f.write(f'[Desktop Entry]\nType=Application\nName={name}\nExec={command}\n')
        spawn(command.split())
    else:
        if os.path.exists(entry):
            os.unlink(entry)
        run(['pkill', '-u', str(os.getuid()), '-f', '/usr/bin/' + command.split()[0]], 5)


def set_access(key, on):
    if key == 'reader':
        helper('reader', 'orca --replace', on)
    elif key == 'keys':
        helper('keys', 'onboard', on)
    elif key == 'calm':
        kwrite('kdeglobals', 'KDE', 'AnimationDurationFactor', 0 if on else 1)
        run(['qdbus', 'org.kde.KWin', '/KWin', 'reconfigure'], 8)
    elif key in ('sticky', 'slow', 'flash'):
        group, name = {
            'sticky': ('Keyboard', 'StickyKeys'),
            'slow': ('Keyboard', 'SlowKeys'),
            'flash': ('Bell', 'VisibleBell'),
        }[key]
        kwrite('kaccessrc', group, name, bool(on))
        run(['pkill', '-HUP', '-u', str(os.getuid()), 'kaccess'], 5)
        spawn(['kaccess'])


def set_cursor(size):
    size = size if size in (24, 36, 48) else 24
    kwrite('kcminputrc', 'Mouse', 'cursorSize', size)
    run(
        [
            'plasma-apply-cursortheme',
            '--size',
            str(size),
            kread('kcminputrc', 'Mouse', 'cursorTheme', 'breeze_cursors') or 'breeze_cursors',
        ],
        10,
    )
