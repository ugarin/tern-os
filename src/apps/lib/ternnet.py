"""Wi-Fi and network control over NetworkManager's D-Bus interface.

Passwords go straight to NetworkManager. They never end up on a command line,
where any other user of the PC could read them.
"""

import getpass
import grp
import re
import time
import uuid

import dbus

from ternlib import run

NM = 'org.freedesktop.NetworkManager'
ROOT = '/org/freedesktop/NetworkManager'
WIFI, ETHERNET = 2, 1
HOTSPOT = 'Tern Hotspot'
ANY = dbus.ObjectPath('/')

# 802.11 access point flags
PRIVACY = 0x1
PSK, EAP, SAE, OWE = 0x100, 0x200, 0x400, 0x800

IDLE, NEED_AUTH, GETTING_ADDRESS, CONNECTED, FAILED = 30, 60, 70, 100, 120
WRONG_PASSWORD = (7, 8, 9, 10, 11)


class Network:
    def __init__(self):
        self.bus = dbus.SystemBus(private=True)
        self.nm = self.proxy(ROOT)

    def proxy(self, path):
        return self.bus.get_object(NM, path, introspect=False)

    def get(self, path, iface, prop):
        return self.proxy(path).Get(
            f'{NM}.{iface}' if iface else NM, prop, dbus_interface='org.freedesktop.DBus.Properties'
        )

    def devices(self, kind):
        found = self.nm.GetDevices(dbus_interface=NM)
        return [d for d in found if self.get(d, 'Device', 'DeviceType') == kind]

    def wifi_device(self):
        # cards that are switched off or claimed by something else come last
        cards = sorted(self.devices(WIFI), key=lambda d: -int(self.get(d, 'Device', 'State')))
        return cards[0] if cards else None

    # -- saved networks ----------------------------------------------------
    def saved(self):
        """{ssid: (settings path, settings)} for every stored Wi-Fi network."""
        out = {}
        settings = self.proxy(ROOT + '/Settings')
        for path in settings.ListConnections(dbus_interface=NM + '.Settings'):
            conf = self.proxy(path).GetSettings(dbus_interface=NM + '.Settings.Connection')
            wifi = conf.get('802-11-wireless')
            if wifi and wifi.get('mode', 'infrastructure') == 'infrastructure':
                out[text(wifi['ssid'])] = (path, conf)
        return out

    # -- what the settings page shows --------------------------------------
    def status(self):
        enabled = bool(self.get(ROOT, None, 'WirelessEnabled'))
        switch = bool(self.get(ROOT, None, 'WirelessHardwareEnabled'))
        card = self.wifi_device()
        info = {
            'ok': True,
            'card': bool(card),
            'on': enabled and switch,
            'blocked': not switch,
            'networks': [],
            'current': None,
            'wired': self.wired(),
            'hotspot': self.hotspot_on(),
            'internet': int(self.get(ROOT, None, 'Connectivity')),
            'vpn': self.vpns(),
        }
        if card:
            info['name'] = str(self.get(card, 'Device', 'Interface'))
            if info['on']:
                info['networks'], info['current'] = self.networks(card)
        return info

    def networks(self, card):
        saved = self.saved()
        active = self.get(card, 'Device.Wireless', 'ActiveAccessPoint')
        best = {}
        for path in self.get(card, 'Device.Wireless', 'AccessPoints'):
            try:
                props = self.proxy(path).GetAll(
                    NM + '.AccessPoint', dbus_interface='org.freedesktop.DBus.Properties'
                )
            except dbus.DBusException:
                continue  # it went out of range while we were looking
            ssid = text(props['Ssid'])
            if not ssid:
                continue
            entry = {
                'ssid': ssid,
                'signal': int(props['Strength']),
                'security': security(props),
                'band': band(int(props['Frequency'])),
                'saved': ssid in saved,
                'active': path == active,
            }
            old = best.get(ssid)
            if not old or entry['active'] or (not old['active'] and entry['signal'] > old['signal']):
                best[ssid] = entry
        current = next((n for n in best.values() if n['active']), None)
        if current:
            current.update(self.address(card))
        rows = sorted(best.values(), key=lambda n: (not n['active'], not n['saved'], -n['signal']))
        return rows, current

    def address(self, device):
        path = self.get(device, 'Device', 'Ip4Config')
        if path == '/':
            return {'ip': '', 'gateway': '', 'dns': ''}
        addresses = self.get(path, 'IP4Config', 'AddressData')
        servers = self.get(path, 'IP4Config', 'NameserverData')
        return {
            'ip': str(addresses[0]['address']) if addresses else '',
            'gateway': str(self.get(path, 'IP4Config', 'Gateway')),
            'dns': ', '.join(str(s['address']) for s in servers),
        }

    def wired(self):
        for device in self.devices(ETHERNET):
            if int(self.get(device, 'Device', 'State')) == CONNECTED:
                return {'name': str(self.get(device, 'Device', 'Interface')), **self.address(device)}
        return None

    # -- actions -----------------------------------------------------------
    def radio(self, on):
        if on:
            run(['rfkill', 'unblock', 'wifi'], 5)
        self.bus.call_blocking(NM, ROOT, 'org.freedesktop.DBus.Properties', 'Set', 'ssv',
                               (NM, 'WirelessEnabled', dbus.Boolean(on)))

    def rescan(self):
        card = self.wifi_device()
        if not card:
            return
        before = self.get(card, 'Device.Wireless', 'LastScan')
        try:
            self.proxy(card).RequestScan(dbus.Dictionary({}, signature='sv'), dbus_interface=NM + '.Device.Wireless')
        except dbus.DBusException:
            pass            # a scan is already running
        for _ in range(40):
            time.sleep(.25)
            if self.get(card, 'Device.Wireless', 'LastScan') != before:
                break

    def connect(self, ssid, kind, password='', user='', hidden=False):
        card = self.wifi_device()
        if not card:
            return fail('This PC has no working Wi-Fi card.')
        known = self.saved().get(ssid)
        created = None
        if known and not password:
            path = known[0]
            active = self.nm.ActivateConnection(path, card, ANY, dbus_interface=NM)
        else:
            if known:
                self.forget(ssid)
            settings = profile(ssid, kind, password, user, hidden)
            created, active = self.nm.AddAndActivateConnection(packed(settings), card, ANY, dbus_interface=NM)
        result = self.wait(card, active, guarded=kind != 'open')
        if not result['ok'] and created:
            self.proxy(created).Delete(dbus_interface=NM + '.Settings.Connection')
        if result['ok']:
            result['msg'] = 'Connected to ' + ssid
        return result

    def wait(self, device, active, limit=45, guarded=True):
        """Follow one connection attempt until it works, fails or times out."""
        started, reason, peak, asking, state = time.time(), 0, 0, None, 0
        while time.time() - started < limit:
            state = int(self.get(device, 'Device', 'State'))
            reason = int(self.get(device, 'Device', 'StateReason')[1]) or reason
            peak = max(peak, state if state < FAILED else 0)
            if state == CONNECTED and self.get(device, 'Device', 'ActiveConnection') == active:
                return {'ok': True}
            if state == FAILED or (state <= IDLE and (peak > IDLE or time.time() - started > 12)):
                break
            # NetworkManager passes through "needs a password" for a moment every time.
            # Staying there means the router turned down the one we gave.
            asking = (asking or time.time()) if state == NEED_AUTH else None
            if asking and time.time() - asking > 2:
                self.disconnect()
                reason = WRONG_PASSWORD[0]
                break
            time.sleep(.25)
        # the router answered but never let us in: almost always the password
        if reason in WRONG_PASSWORD or (guarded and 50 <= peak <= NEED_AUTH):
            return fail('That password did not work. Check it and try again.', wrong=True)
        if reason == 53:
            return fail('That network is not in range.')
        if state == GETTING_ADDRESS or reason in (5, 15, 16, 17):
            return fail('Connected, but the router did not give this PC an address. Restart the router.')
        return fail('Could not connect. Move closer to the router and try again.')

    def disconnect(self):
        card = self.wifi_device()
        if card:
            self.proxy(card).Disconnect(dbus_interface=NM + '.Device')

    def forget(self, ssid):
        known = self.saved().get(ssid)
        if known:
            self.proxy(known[0]).Delete(dbus_interface=NM + '.Settings.Connection')

    def password(self, ssid):
        """The stored password, for reading it out to a guest."""
        known = self.saved().get(ssid)
        if not known:
            return ''
        try:
            secrets = self.proxy(known[0]).GetSecrets(
                '802-11-wireless-security', dbus_interface=NM + '.Settings.Connection'
            )
            return str(secrets['802-11-wireless-security'].get('psk', ''))
        except (dbus.DBusException, KeyError):
            return ''

    # -- hotspot -----------------------------------------------------------
    def hotspot_on(self):
        return any(
            self.get(a, 'Connection.Active', 'Id') == HOTSPOT
            for a in self.get(ROOT, None, 'ActiveConnections')
        )

    def hotspot(self, on, name='', password=''):
        for path in self.proxy(ROOT + '/Settings').ListConnections(dbus_interface=NM + '.Settings'):
            item = self.proxy(path)
            if item.GetSettings(dbus_interface=NM + '.Settings.Connection')['connection']['id'] == HOTSPOT:
                item.Delete(dbus_interface=NM + '.Settings.Connection')
        if not on:
            return {'ok': True, 'msg': 'Hotspot is off'}
        if len(password) < 8:
            return fail('The hotspot password needs at least 8 characters.')
        card = self.wifi_device()
        if not card:
            return fail('This PC has no working Wi-Fi card.')
        settings = profile(name, 'wpa', password)
        settings['connection'].update(id=HOTSPOT, autoconnect=dbus.Boolean(False))
        settings['802-11-wireless'].update(mode='ap', band='bg')
        settings['802-11-wireless-security'].update(
            proto=dbus.Array(['rsn'], 's'),
            pairwise=dbus.Array(['ccmp'], 's'),
            group=dbus.Array(['ccmp'], 's'),
        )
        settings['ipv4'] = {'method': 'shared'}
        settings['ipv6'] = {'method': 'ignore'}
        _, active = self.nm.AddAndActivateConnection(packed(settings), card, ANY, dbus_interface=NM)
        result = self.wait(card, active, 25)
        if result['ok']:
            result['msg'] = f'Other devices can now join {name}'
        else:
            result['msg'] = 'This Wi-Fi card could not start a hotspot.'
        return result

    # -- VPN ---------------------------------------------------------------
    def vpns(self):
        active = {
            str(self.get(a, 'Connection.Active', 'Uuid')) for a in self.get(ROOT, None, 'ActiveConnections')
        }
        rows = []
        for path in self.proxy(ROOT + '/Settings').ListConnections(dbus_interface=NM + '.Settings'):
            conf = self.proxy(path).GetSettings(dbus_interface=NM + '.Settings.Connection')['connection']
            if conf['type'] in ('vpn', 'wireguard'):
                rows.append(
                    {'name': str(conf['id']), 'uuid': str(conf['uuid']), 'on': str(conf['uuid']) in active}
                )
        return sorted(rows, key=lambda v: v['name'].lower())


def import_vpn(path):
    kind = 'wireguard' if path.lower().endswith('.conf') else 'openvpn'
    code, out, err = run(['nmcli', 'connection', 'import', 'type', kind, 'file', path], 20)
    if code:
        return fail('That file is not a VPN profile this PC can read.')
    return {'ok': True, 'msg': 'VPN added'}


def vpn(identity, action):
    if not re.fullmatch(r'[0-9a-f-]{36}', identity) or action not in ('up', 'down', 'delete'):
        return fail('Unknown VPN.')
    code, out, err = run(['nmcli', '-w', '30', 'connection', action, identity], 40)
    if code:
        return fail('The VPN did not answer.' if action == 'up' else 'That did not work.')
    return {'ok': True, 'msg': {'up': 'VPN connected', 'down': 'VPN off', 'delete': 'VPN removed'}[action]}


def packed(settings):
    """NetworkManager wants a{sa{sv}}, which dbus cannot guess from mixed values."""
    return dbus.Dictionary({k: dbus.Dictionary(v, signature='sv') for k, v in settings.items()}, signature='sa{sv}')


def fail(message, **extra):
    return {'ok': False, 'msg': message, **extra}


def text(ssid):
    return bytes(ssid).decode('utf-8', 'replace').strip('\0')


def band(mhz):
    return '6 GHz' if mhz >= 5925 else '5 GHz' if mhz >= 4900 else '2.4 GHz'


def security(ap):
    flags = int(ap['WpaFlags']) | int(ap['RsnFlags'])
    if flags & EAP:
        return 'enterprise'
    if flags & PSK:
        return 'wpa'
    if flags & SAE:
        return 'wpa3'
    if flags & OWE:
        return 'open'
    return 'wep' if int(ap['Flags']) & PRIVACY else 'open'


def profile(ssid, kind, password, user='', hidden=False):
    conf = {
        'connection': {'id': ssid, 'type': '802-11-wireless', 'uuid': str(uuid.uuid4())},
        '802-11-wireless': {'ssid': dbus.ByteArray(ssid.encode()), 'hidden': dbus.Boolean(hidden)},
        'ipv4': {'method': 'auto'},
        'ipv6': {'method': 'auto'},
    }
    guard = {
        'wpa': {'key-mgmt': 'wpa-psk', 'psk': password},
        'wpa3': {'key-mgmt': 'sae', 'psk': password},
        'wep': {'key-mgmt': 'none', 'wep-key0': password},
        'enterprise': {'key-mgmt': 'wpa-eap'},
    }.get(kind)
    if getpass.getuser() not in grp.getgrnam('sudo').gr_mem:
        # standard accounts may only save networks for themselves
        conf['connection']['permissions'] = dbus.Array([f'user:{getpass.getuser()}:'], 's')
    if guard:
        conf['802-11-wireless-security'] = guard
    if kind == 'enterprise':
        conf['802-1x'] = {
            'eap': dbus.Array(['peap'], 's'),
            'phase2-auth': 'mschapv2',
            'identity': user,
            'password': password,
        }
    return conf
