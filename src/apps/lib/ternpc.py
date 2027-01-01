"""The parts of Control Panel that talk to the machine itself."""

import json
import os
import re
import subprocess
import time

from PyQt5.QtCore import pyqtSlot

import ternhw as hw
from ternlib import Backend, kread, kwrite, load, run, save, spawn


def plain(value):
    return value.toVariant() if hasattr(value, 'toVariant') else value


def packages_waiting():
    """[(name, new version, is a security fix)] without needing admin rights."""
    out = run(['apt-get', '-s', '-o', 'Debug::NoLocking=1', 'full-upgrade'], 60)[1]
    return [
        {'name': m[1], 'version': m[2], 'security': '-security' in m[0]}
        for m in re.finditer(r'^Inst (\S+) (?:\[\S+\] )?\((\S+) .*$', out, re.M)
    ]


def list_age():
    """Days since the package lists were last refreshed, or -1."""
    try:
        return int((time.time() - os.path.getmtime('/var/lib/apt/lists/partial')) // 86400)
    except OSError:
        return -1


class PcSettings(Backend):
    """Every slow call goes through work(), so the window never freezes."""

    # -- network -----------------------------------------------------------
    def net(self, tag, method, *args):
        def job():
            import dbus
            from ternnet import Network

            try:
                answer = getattr(Network(), method)(*args)
            except dbus.DBusException as error:
                name = error.get_dbus_name() or ''
                if 'PermissionDenied' in name or 'NotAuthorized' in name:
                    return hw.bad('You need an administrator for that.')
                return hw.bad('The network service is not answering. Try Fix problems.')
            return answer if answer is not None else hw.good()

        self.work(tag, job)

    @pyqtSlot()
    def wifi(self):
        self.net('wifi', 'status')

    @pyqtSlot()
    def wifiScan(self):
        self.net('wifi-scan', 'rescan')

    @pyqtSlot(bool)
    def wifiRadio(self, on):
        self.net('wifi-change', 'radio', on)

    @pyqtSlot(str, str, str, str, bool)
    def wifiJoin(self, ssid, kind, password, user, hidden):
        self.net('wifi-join', 'connect', ssid, kind, password, user, hidden)

    @pyqtSlot()
    def wifiLeave(self):
        self.net('wifi-change', 'disconnect')

    @pyqtSlot(str)
    def wifiForget(self, ssid):
        self.net('wifi-change', 'forget', ssid)

    @pyqtSlot(str)
    def wifiPassword(self, ssid):
        def job():
            from ternnet import Network

            return {'ok': True, 'ssid': ssid, 'password': Network().password(ssid)}

        self.work('wifi-password', job)

    @pyqtSlot(bool, str, str)
    def hotspot(self, on, name, password):
        if on:
            save('hotspot.json', {'name': name})
        self.net('wifi-change', 'hotspot', on, name, password)

    @pyqtSlot(result=str)
    def hotspotName(self):
        return load('hotspot.json', {}).get('name') or os.uname().nodename

    @pyqtSlot(str)
    def vpnImport(self, path):
        from ternnet import import_vpn

        self.work('wifi-change', import_vpn, path)

    @pyqtSlot(str, str)
    def vpn(self, identity, action):
        from ternnet import vpn

        self.work('wifi-change', vpn, identity, action)

    # -- sound -------------------------------------------------------------
    @pyqtSlot()
    def sound(self):
        self.work('sound', hw.sound)

    @pyqtSlot(str, str, int)
    def soundVolume(self, kind, target, level):
        self.work('', hw.sound_volume, kind, target, level)

    @pyqtSlot(str, str, bool)
    def soundMute(self, kind, target, on):
        self.work('sound-change', hw.sound_mute, kind, target, on)

    @pyqtSlot(str, str)
    def soundDefault(self, kind, target):
        self.work('sound-change', hw.sound_default, kind, target)

    @pyqtSlot()
    def soundTest(self):
        hw.sound_test()

    @pyqtSlot(str, bool)
    def soundOption(self, key, on):
        if key == 'boost':
            kwrite('plasmaparc', 'General', 'VolumeOverdrive', on)
        elif key == 'startup':
            kwrite('ternrc', 'Sound', 'Startup', on)
        elif key == 'effects':
            kwrite('kdeglobals', 'Sounds', 'Enable', on)

    # -- display -----------------------------------------------------------
    @pyqtSlot()
    def display(self):
        self.work(
            'display',
            lambda: {
                'screens': hw.screens(),
                'light': hw.brightness(),
                'night': hw.night(),
                'scale': hw.interface_scale(),
            },
        )

    @pyqtSlot(int, str)
    def setBrightness(self, level, how):
        self.work('', hw.set_brightness, level, how)

    @pyqtSlot(str, str, str)
    def setScreen(self, name, key, value):
        self.work('display-change', hw.set_screen, name, key, value)

    @pyqtSlot(float)
    def setScale(self, factor):
        self.work('display-change', hw.set_interface_scale, factor)

    @pyqtSlot(bool, int, bool)
    def setNight(self, on, warm, auto):
        self.work('', hw.set_night, on, warm, auto)

    # -- Bluetooth ---------------------------------------------------------
    @pyqtSlot()
    def bluetooth(self):
        self.work('bluetooth', hw.bluetooth)

    @pyqtSlot(bool)
    def bluetoothPower(self, on):
        self.work('bluetooth-change', hw.bluetooth_power, on)

    @pyqtSlot(str, str)
    def bluetoothDo(self, mac, action):
        self.work('bluetooth-change', hw.bluetooth_do, mac, action)

    # -- power -------------------------------------------------------------
    @pyqtSlot()
    def power(self):
        self.work('power', hw.power)

    @pyqtSlot(str)
    def setPowerMode(self, mode):
        self.work('power-change', hw.set_power_mode, mode)

    @pyqtSlot(str, str, int)
    def setIdle(self, profile, what, minutes):
        self.work('power-change', hw.set_idle, profile, what, minutes)

    # -- mouse and keyboard ------------------------------------------------
    @pyqtSlot()
    def inputs(self):
        self.work('inputs', lambda: {**hw.input_settings(), 'keys': hw.keyboard()})

    @pyqtSlot(str, str, 'QVariant')
    def setInput(self, group, key, value):
        self.work('', hw.set_input, group, key, plain(value))

    @pyqtSlot('QVariant')
    def setLayouts(self, ids):
        self.work('inputs-change', hw.set_layouts, [str(i) for i in plain(ids)])

    @pyqtSlot(int, int, bool)
    def setTyping(self, delay, rate, numlock):
        self.work('', hw.set_typing, delay, rate, numlock)

    # -- accessibility -----------------------------------------------------
    @pyqtSlot()
    def access(self):
        self.work('access', hw.access)

    @pyqtSlot(str, bool)
    def setAccess(self, key, on):
        self.work('access-change', hw.set_access, key, on)

    @pyqtSlot(int)
    def setCursor(self, size):
        self.work('access-change', hw.set_cursor, size)

    # -- language, region and time -----------------------------------------
    LANGUAGES = [
        ('en_US', 'English (US)'),
        ('en_GB', 'English (UK)'),
        ('sr_RS', 'Српски'),
        ('sr_RS@latin', 'Srpski (latinica)'),
        ('hr_HR', 'Hrvatski'),
        ('bs_BA', 'Bosanski'),
        ('sl_SI', 'Slovenščina'),
        ('mk_MK', 'Македонски'),
        ('de_DE', 'Deutsch'),
        ('fr_FR', 'Français'),
        ('es_ES', 'Español'),
        ('it_IT', 'Italiano'),
        ('pt_PT', 'Português'),
        ('pt_BR', 'Português (Brasil)'),
        ('pl_PL', 'Polski'),
        ('cs_CZ', 'Čeština'),
        ('sk_SK', 'Slovenčina'),
        ('hu_HU', 'Magyar'),
        ('ro_RO', 'Română'),
        ('bg_BG', 'Български'),
        ('el_GR', 'Ελληνικά'),
        ('tr_TR', 'Türkçe'),
        ('ru_RU', 'Русский'),
        ('uk_UA', 'Українська'),
        ('nl_NL', 'Nederlands'),
        ('sv_SE', 'Svenska'),
        ('da_DK', 'Dansk'),
        ('nb_NO', 'Norsk'),
        ('fi_FI', 'Suomi'),
    ]

    @pyqtSlot()
    def region(self):
        def job():
            show = dict(l.split('=', 1) for l in run(['timedatectl', 'show'], 8)[1].splitlines() if '=' in l)
            lang = kread('plasma-localerc', 'Formats', 'LANG', '') or os.environ.get('LANG', 'en_US.UTF-8')
            code = lang.replace('.UTF-8', '')
            return {
                'zone': show.get('Timezone', ''),
                'auto': show.get('NTP') == 'yes',
                'lang': code,
                'zones': run(['timedatectl', 'list-timezones'], 8)[1].split(),
                'langs': [{'id': i, 'name': n} for i, n in self.LANGUAGES],
                'day24': not re.search('ap', kread('plasma-localerc', 'Formats', 'TernClock', ''), re.I),
            }

        self.work('region', job)

    @pyqtSlot(str)
    def setLanguage(self, code):
        if code not in dict(self.LANGUAGES):
            return

        def job():
            answer = self._admin(['language', code], '')
            if not answer['ok']:
                return answer
            base, at, variant = code.partition('@')
            kwrite('plasma-localerc', 'Formats', 'LANG', code if at else base + '.UTF-8')
            short = base.split('_')[0]
            order = [code, short + at + variant, base, short, 'en_US'] if at else [base, short, 'en_US']
            kwrite('plasma-localerc', 'Translations', 'LANGUAGE', ':'.join(dict.fromkeys(order)))
            return hw.good('Sign out and back in to switch language')

        self.work('region-change', job)

    # -- updates, drivers, repairs -----------------------------------------
    @pyqtSlot()
    def updates(self):
        self.work(
            'updates',
            lambda: {
                'list': packages_waiting(),
                'age': list_age(),
                'restart': os.path.exists('/run/reboot-required'),
            },
        )

    @pyqtSlot()
    def drivers(self):
        def job():
            out = run(['ubuntu-drivers', 'devices'], 40)[1]
            rows, device = [], ''
            for line in out.splitlines():
                if line.startswith('model'):
                    device = line.split(':', 1)[1].strip()
                m = re.match(r'driver\s*:\s*(\S+)\s*-\s*(.*)', line)
                if m and 'builtin' not in m[2]:
                    rows.append(
                        {
                            'device': device or 'A device',
                            'package': m[1],
                            'best': 'recommended' in m[2],
                            'installed': run(['dpkg', '-s', m[1]], 5)[0] == 0,
                        }
                    )
            return {'list': rows}

        self.work('drivers', job)

    @pyqtSlot()
    def firmware(self):
        def job():
            try:
                found = json.loads(run(['fwupdmgr', 'get-updates', '--json'], 60)[1] or '{}')
            except ValueError:
                found = {}
            return {'list': [d.get('Name', 'Device') for d in found.get('Devices', [])]}

        self.work('firmware', job)

    @pyqtSlot(str)
    def repair(self, what):
        """Repairs that only touch your own session and need no password."""

        def job():
            if what == 'sound':
                run(['systemctl', '--user', 'restart', 'wireplumber', 'pipewire', 'pipewire-pulse'], 20)
                time.sleep(2)
                return (
                    hw.good('Sound restarted')
                    if hw.sound()['outputs']
                    else hw.bad('Restarted, but no speaker was found. Check the cable.')
                )
            if what == 'desktop':
                run(['systemctl', '--user', 'restart', 'plasma-plasmashell'], 30)
                return hw.good('Desktop restarted')
            if what == 'bar':
                code = run(['tern-layout', load('layout.json', {}).get('layout', 'dock')], 60)[0]
                return (
                    hw.good('Bar and dock are back to normal')
                    if code == 0
                    else hw.bad('That did not work. Sign out and back in.')
                )
            if what == 'windows':
                spawn(['kwin_x11', '--replace'])
                return hw.good('Window effects restarted')
            return hw.bad('Unknown repair.')

        self.work('repair', job)

    @pyqtSlot()
    def checkup(self):
        """A quick look at the usual suspects."""

        def job():
            rows = []

            def add(name, ok, text, fix=''):
                rows.append({'name': name, 'ok': ok, 'text': text, 'fix': fix})

            online = run(['nmcli', '-t', 'networking', 'connectivity', 'check'], 15)[1]
            add(
                'Internet',
                online == 'full',
                {
                    'full': 'Working',
                    'portal': 'The network wants you to sign in on a web page',
                    'limited': 'Connected to a network, but it has no internet',
                }.get(online, 'Not connected'),
                'network',
            )
            add(
                'Sound',
                bool(hw.sound()['outputs']),
                'Working' if hw.sound()['outputs'] else 'No speaker or headphones found',
                'sound',
            )
            disk = os.statvfs('/')
            free = disk.f_bavail * disk.f_frsize / 1e9
            add('Storage', free > 5, f'{free:.0f} GB free', 'clean')
            broken = run(['dpkg', '--audit'], 20)[1]
            add(
                'Installed apps',
                not broken,
                'No damaged packages' if not broken else 'Some packages did not finish installing',
                'apps',
            )
            failed = [
                u for u in run(['systemctl', '--failed', '--plain', '--no-legend'], 10)[1].splitlines() if u
            ]
            add(
                'System services',
                not failed,
                (
                    'All running'
                    if not failed
                    else 'Stopped: ' + ', '.join(u.split()[0].replace('.service', '') for u in failed[:3])
                ),
            )
            clock = run(['timedatectl', 'show', '-p', 'NTP', '--value'], 8)[1]
            add('Clock', clock == 'yes', 'Sets itself' if clock == 'yes' else 'Set by hand', 'clock')
            return {'list': rows}

        self.work('checkup', job)

    # -- storage -----------------------------------------------------------
    @pyqtSlot()
    def storage(self):
        def job():
            rows = []
            listing = json.loads(
                run(
                    [
                        'lsblk',
                        '-J',
                        '-b',
                        '-o',
                        'NAME,SIZE,FSUSED,FSSIZE,MOUNTPOINT,LABEL,MODEL,TYPE,RM,FSTYPE',
                    ],
                    8,
                )[1]
                or '{}'
            )

            def walk(items, model, removable):
                for d in items:
                    name, rm = d.get('model') or model, d.get('rm') or removable
                    if (
                        d.get('fssize')
                        and d.get('mountpoint')
                        and not d['mountpoint'].startswith(('/boot', '/snap', '/cdrom'))
                        and d['type'] != 'loop'
                    ):
                        rows.append(
                            {
                                'name': d.get('label')
                                or ('This PC' if d['mountpoint'] == '/' else name or d['name']),
                                'path': d['mountpoint'],
                                'used': int(d['fsused'] or 0) / 1e9,
                                'size': int(d['fssize']) / 1e9,
                                'usb': bool(rm),
                            }
                        )
                    walk(d.get('children', []), name, rm)

            walk(listing.get('blockdevices', []), '', False)

            def size(path):
                out = run(['du', '-sb', '--one-file-system', os.path.expanduser(path)], 30)[1]
                return int(out.split()[0]) / 1e9 if out else 0

            return {'disks': rows, 'trash': size('~/.local/share/Trash'), 'cache': size('~/.cache')}

        self.work('storage', job)

    @pyqtSlot()
    def emptyTrash(self):
        self.work(
            'storage-change',
            lambda: (
                hw.good('Trash emptied')
                if run(['ktrash5', '--empty'], 120)[0] == 0
                else hw.bad('The trash could not be emptied.')
            ),
        )

    # -- screen saver ------------------------------------------------------
    @pyqtSlot(result='QVariant')
    def saver(self):
        from ternsaver import available
        conf = {'on': True, 'name': 'flurry', 'minutes': 5, **load('saver.json', {})}
        return {**conf, 'all': [{'id': k, 'title': v[0], 'gl': v[1]} for k, v in available().items()]}

    @pyqtSlot(bool, str, int)
    def setSaver(self, on, name, minutes):
        from ternsaver import available
        if name in available():
            save('saver.json', {'on': on, 'name': name, 'minutes': max(1, min(60, minutes))})

    # -- Claude ------------------------------------------------------------
    HIDE = os.path.expanduser('~/.local/share/applications/tern-claude.desktop')

    @pyqtSlot(result='QVariant')
    def claude(self):
        return {'installed': run(['which', 'claude-desktop'], 5)[0] == 0, 'shown': not os.path.exists(self.HIDE)}

    @pyqtSlot(bool)
    def showClaude(self, on):
        if on and os.path.exists(self.HIDE):
            os.unlink(self.HIDE)
        elif not on:
            os.makedirs(os.path.dirname(self.HIDE), exist_ok=True)
            with open(self.HIDE, 'w') as f:
                f.write('[Desktop Entry]\nType=Application\nName=Claude\nExec=tern-claude\nHidden=true\n')
        spawn(['kbuildsycoca5'])

    # -- screen time -------------------------------------------------------
    @pyqtSlot(result='QVariant')
    def screenTime(self):
        return load('screen-time.json', {})

    @pyqtSlot(str, int, int, int, int)
    def setScreenTime(self, user, weekday, weekend, start, end):
        def job():
            command = ['screen-time', user] + (
                [str(weekday), str(weekend), str(start), str(end)]
                if weekday >= 0
                else ['off', '0', '0', '24']
            )
            answer = self._admin(command, '')
            if answer['ok']:
                stored = load('screen-time.json', {})
                stored.pop(user, None)
                if weekday >= 0:
                    stored[user] = {'weekday': weekday, 'weekend': weekend, 'start': start, 'end': end}
                save('screen-time.json', stored)
                answer['msg'] = 'Limits saved' if weekday >= 0 else 'Limits removed'
            return answer

        self.work('screen-time', job)
