"""Understands app files from Windows, macOS, iOS, Android and Linux. No GUI code here."""

import glob, hashlib, io, json, os, plistlib, re, shutil, struct, subprocess, tempfile, urllib.request, zipfile
from ternlib import run, spawn

CACHE = os.path.expanduser('~/.cache/tern')
MACAPPS = os.path.expanduser('~/Applications')


def size(p):
    n = (
        sum(
            os.path.getsize(os.path.join(d, f))
            for d, _, fs in os.walk(p)
            for f in fs
            if os.path.isfile(os.path.join(d, f))
        )
        if os.path.isdir(p)
        else os.path.getsize(p)
    )
    for u in ('bytes', 'KB', 'MB', 'GB'):
        if n < 1024 or u == 'GB':
            return f'{n:.0f} {u}' if u == 'bytes' else f'{n:.1f} {u}'
        n /= 1024


def _icon_out(p):
    os.makedirs(CACHE, exist_ok=True)
    return f'{CACHE}/{hashlib.sha1(p.encode()).hexdigest()[:16]}.png'


KIND = {
    '.exe': 'exe',
    '.msi': 'exe',
    '.bat': 'exe',
    '.cmd': 'exe',
    '.lnk': 'exe',
    '.app': 'app',
    '.dmg': 'dmg',
    '.pkg': 'pkg',
    '.ipa': 'ipa',
    '.apk': 'apk',
    '.deb': 'deb',
    '.rpm': 'rpm',
    '.appimage': 'appimage',
    '.flatpakref': 'flatpak',
    '.flatpak': 'flatpak',
    '.jar': 'jar',
    '.sh': 'script',
    '.run': 'script',
    '.bin': 'script',
}


def kind(p):
    p = p.rstrip('/')
    k = KIND.get(os.path.splitext(p)[1].lower())
    if k:
        return k
    try:
        h = open(p, 'rb').read(8)
    except OSError:
        return ''
    if h[:2] == b'MZ':
        return 'exe'
    if h[:4] == b'\x7fELF':
        return 'elf'
    if h[:4] in (b'\xcf\xfa\xed\xfe', b'\xca\xfe\xba\xbe', b'\xce\xfa\xed\xfe'):
        return 'macho'
    if h[:2] == b'#!':
        return 'script'
    return ''


def pe(p):
    r = {'arch': '', 'gui': True, 'net': False}
    try:
        with open(p, 'rb') as f:
            d = f.read(4096)
        o = struct.unpack_from('<I', d, 0x3C)[0]
        if d[:2] != b'MZ' or d[o : o + 4] != b'PE\0\0':
            return r
        m = struct.unpack_from('<H', d, o + 4)[0]
        r['arch'] = {0x14C: '32-bit', 0x8664: '64-bit', 0xAA64: 'ARM64', 0x1C4: 'ARM'}.get(m, '')
        mg = struct.unpack_from('<H', d, o + 24)[0]
        r['gui'] = struct.unpack_from('<H', d, o + 24 + 68)[0] != 3
        dd = o + 24 + (96 if mg == 0x10B else 112) + 14 * 8
        r['net'] = dd + 4 <= len(d) and struct.unpack_from('<I', d, dd)[0] != 0
    except (struct.error, OSError):
        pass
    return r


def exe_icon(p):
    out = _icon_out(p)
    if os.path.exists(out):
        return out
    with tempfile.TemporaryDirectory() as t:
        run(['wrestool', '-x', '-t', '14', '-o', t, p], 15)
        best = None
        from PIL import Image

        for i in glob.glob(t + '/*'):
            try:
                im = Image.open(i)
                im.size
                if best is None or im.size[0] > best.size[0]:
                    im.load()
                    best = im
            except Exception:
                pass
        if best:
            best.convert('RGBA').save(out)
            return out
    return ''


CPU = {
    0x01000007: 'Intel 64-bit',
    0x0100000C: 'Apple Silicon',
    7: 'Intel 32-bit',
    12: 'ARM 32-bit',
    18: 'PowerPC',
}


def macho(data):
    """-> (list of cpu names, encrypted?)"""

    def one(b):
        if len(b) < 32:
            return None, False
        mg = b[:4]
        le = mg in (b'\xcf\xfa\xed\xfe', b'\xce\xfa\xed\xfe')
        e = '<' if le else '>'
        if not le and mg not in (b'\xfe\xed\xfa\xcf', b'\xfe\xed\xfa\xce'):
            return None, False
        c, _, _, n, _ = struct.unpack_from(e + 'IIIII', b, 4)
        o = 32 if mg[0] in (0xCF,) or mg[3] == 0xCF else 28
        enc = False
        for _ in range(min(n, 400)):
            if o + 8 > len(b):
                break
            cmd, sz = struct.unpack_from(e + 'II', b, o)
            if cmd in (0x21, 0x2C) and o + 20 <= len(b):
                enc = struct.unpack_from(e + 'I', b, o + 16)[0] != 0
            if sz < 8:
                break
            o += sz
        return CPU.get(c, 'unknown'), enc

    if data[:4] == b'\xca\xfe\xba\xbe':
        n = struct.unpack_from('>I', data, 4)[0]
        a, enc = [], False
        if n > 20:
            return [], False
        for i in range(n):
            _, _, off, sz, _ = struct.unpack_from('>IIIII', data, 8 + i * 20)
            c, x = one(data[off : off + 65536])
            if c:
                a.append(c)
                enc |= x
        return a, enc
    c, enc = one(data)
    return ([c] if c else []), enc


def app_info(d):
    d = d.rstrip('/')
    r = {'title': os.path.basename(d)[:-4], 'version': '', 'icon': '', 'arch': [], 'exe': ''}
    try:
        pl = plistlib.load(open(d + '/Contents/Info.plist', 'rb'))
    except Exception:
        return r
    r['title'] = str(pl.get('CFBundleDisplayName') or pl.get('CFBundleName') or r['title'])
    r['version'] = str(pl.get('CFBundleShortVersionString', ''))
    ex = os.path.basename(str(pl.get('CFBundleExecutable', '')))
    r['exe'] = f'{d}/Contents/MacOS/{ex}' if ex else ''
    try:
        r['arch'] = macho(open(r['exe'], 'rb').read(64 << 20))[0]
    except (OSError, struct.error):
        pass
    ic = os.path.basename(str(pl.get('CFBundleIconFile', '')))
    ic += '' if ic.endswith('.icns') or not ic else '.icns'
    f = f'{d}/Contents/Resources/{ic}'
    if ic and os.path.exists(f):
        out = _icon_out(d)
        try:
            from PIL import Image

            im = Image.open(f)
            im.load()
            im.convert('RGBA').save(out)
            r['icon'] = out
        except Exception:
            pass
    return r


def ipa_info(p):
    r = {'title': os.path.basename(p)[:-4], 'version': '', 'icon': '', 'minos': '', 'enc': False, 'id': ''}
    with zipfile.ZipFile(p) as z:
        ns = z.namelist()
        pn = next((n for n in ns if re.match(r'^Payload/[^/]+\.app/Info\.plist$', n)), None)
        if not pn:
            raise ValueError('This .ipa has no app inside.')
        pl = plistlib.loads(z.read(pn))
        base = pn[:-10]
        r.update(
            title=str(pl.get('CFBundleDisplayName') or pl.get('CFBundleName') or r['title']),
            version=str(pl.get('CFBundleShortVersionString', '')),
            minos=str(pl.get('MinimumOSVersion', '')),
            id=str(pl.get('CFBundleIdentifier', '')),
        )
        ex = base + str(pl.get('CFBundleExecutable', ''))
        if ex in ns:
            try:
                r['enc'] = macho(z.open(ex).read(48 << 20))[1]
            except struct.error:
                pass
        pn = sorted(
            (
                n
                for n in ns
                if n.startswith(base)
                and '/' not in n[len(base) :]
                and 'icon' in n.lower()
                and n.endswith('.png')
            ),
            key=lambda n: -z.getinfo(n).file_size,
        )
        for n in pn[:4]:
            try:
                _png(z.read(n), _icon_out(p))
                r['icon'] = _icon_out(p)
                break
            except Exception:
                pass
    return r


def _png(data, out):
    """iOS icons use Apple's CgBI PNG variant; convert to a normal PNG."""
    import zlib
    from PIL import Image

    if b'CgBI' not in data[:32]:
        Image.open(io.BytesIO(data)).convert('RGBA').save(out)
        return
    o, idat, w, h = 8, b'', 0, 0
    while o < len(data):
        n, t = struct.unpack('>I4s', data[o : o + 8])
        b = data[o + 8 : o + 8 + n]
        o += n + 12
        if t == b'IHDR':
            w, h, bd, ct = struct.unpack('>IIBB', b[:10])
        if t == b'IDAT':
            idat += b
        if t == b'IEND':
            break
    if bd != 8 or ct != 6 or w * h > 4096 * 4096:
        raise ValueError
    raw = zlib.decompress(idat, -15)

    def chunk(t, b):
        return struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b))

    im = Image.open(
        io.BytesIO(
            b'\x89PNG\r\n\x1a\n'
            + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw))
            + chunk(b'IEND', b'')
        )
    )
    b, g, r, a = im.split()
    Image.merge('RGBA', (r, g, b, a)).save(out)


def inspect(p):
    p = os.path.abspath(p)
    k = kind(p)
    r = {
        'path': p,
        'kind': k,
        'title': os.path.basename(p.rstrip('/')),
        'icon': '',
        'facts': [],
        'status': '',
        'level': 'good',
        'action': '',
        'extra': [],
    }
    if not os.path.exists(p):
        r.update(level='bad', status='This file no longer exists.')
        return r
    f = r['facts']
    f.append(['Size', size(p)])
    if k == 'exe':
        r['icon'] = 'application-x-ms-dos-executable'
        f.insert(0, ['Type', 'Windows app' if not p.lower().endswith('.msi') else 'Windows installer'])
        if open(p, 'rb').read(2) == b'MZ':
            i = pe(p)
            r['icon'] = exe_icon(p) or r['icon']
            if i['arch']:
                f.append(['Built for', i['arch'] + ' Windows' + (', .NET' if i['net'] else '')])
            if i['arch'].startswith('ARM'):
                r.update(
                    level='bad',
                    status='This was built for ARM Windows PCs. Look for the x86 or x64 download instead.',
                )
                return r
        r.update(
            action='run',
            status='Runs through Wine, the Windows compatibility layer. Most apps and many games work. Apps with kernel anti-cheat or special drivers do not.',
            extra=['window', 'space'],
        )
    elif k == 'app':
        i = app_info(p)
        r.update(title=i['title'], icon=i['icon'] or 'application-x-tern-macapp')
        f.insert(0, ['Type', 'Mac app'])
        i['version'] and f.append(['Version', i['version']])
        i['arch'] and f.append(['Built for', ', '.join(i['arch'])])
        _mac(r, i['arch'])
    elif k in ('dmg', 'pkg'):
        r['icon'] = 'application-x-apple-diskimage'
        f.insert(0, ['Type', 'Mac disk image' if k == 'dmg' else 'Mac installer package'])
        r.update(
            action='unpack' if k == 'dmg' else 'macpkg',
            status='Tern will unpack this image and show you the app inside.' if k == 'dmg' else '',
        )
        if k == 'pkg':
            _mac(r, [])
            r['action'] = r['action'] if r['action'] == 'macsetup' else 'macpkg'
    elif k == 'macho':
        r['icon'] = 'application-x-tern-macapp'
        f.insert(0, ['Type', 'Mac command-line program'])
        _mac(r, macho(open(p, 'rb').read(8 << 20))[0])
    elif k == 'ipa':
        try:
            i = ipa_info(p)
        except Exception as e:
            r.update(level='bad', status=str(e) or 'This .ipa is damaged.', icon='application-x-tern-ipa')
            return r
        r.update(title=i['title'], icon=i['icon'] or 'application-x-tern-ipa', action='ios')
        f.insert(0, ['Type', 'iPhone / iPad app'])
        i['version'] and f.append(['Version', i['version']])
        i['minos'] and f.append(['Needs', 'iOS ' + i['minos'] + ' or later'])
        i['id'] and f.append(['App ID', i['id']])
        f.append(['Copy protection', 'Locked to the buyer (store copy)' if i['enc'] else 'None found'])
        r.update(
            level='warn',
            status='iPhone apps cannot run on a PC. You can unpack this one, or install it onto an iPhone or iPad plugged in by USB, if the app is signed for that device.',
        )
    elif k == 'apk':
        r.update(
            icon='application-vnd.android.package-archive',
            action='android',
            level='warn',
            status='Tern can install this onto an Android phone plugged in by USB (turn on USB debugging first).',
        )
        f.insert(0, ['Type', 'Android app'])
    elif k == 'deb':
        r['icon'] = 'application-x-deb'
        f.insert(0, ['Type', 'Linux package (.deb)'])
        c, o, _ = run(['dpkg-deb', '-f', p, 'Package', 'Version', 'Architecture', 'Description'])
        d = dict(re.findall(r'^(\w+): (.*)$', o, re.M))
        r['title'] = d.get('Package', r['title'])
        d.get('Version') and f.append(['Version', d['Version']])
        d.get('Description') and f.append(['About', d['Description']])
        if c:
            r.update(level='bad', status='This package is damaged.')
        elif d.get('Architecture') not in ('amd64', 'all', 'i386'):
            r.update(level='bad', status=f"Built for {d.get('Architecture')} computers, not this one.")
        else:
            r.update(action='deb', status='Native Linux app. Installing asks for an administrator password.')
    elif k == 'rpm':
        r.update(
            icon='application-x-rpm',
            action='rpm',
            level='warn',
            status='This package type is converted first. Most simple apps work.',
        )
        f.insert(0, ['Type', 'Linux package (.rpm)'])
    elif k == 'appimage':
        r.update(
            icon='application-vnd.appimage',
            action='appimage',
            status='Portable Linux app. Runs without installing.',
            title=re.sub(r'\.appimage$', '', r['title'], flags=re.I),
            extra=['addmenu'],
        )
        f.insert(0, ['Type', 'Linux AppImage'])
    elif k == 'flatpak':
        r.update(
            icon='application-vnd.flatpak',
            action='flatpak',
            status='Sandboxed Linux app. Installs just for you.',
        )
        f.insert(0, ['Type', 'Flatpak'])
    elif k == 'jar':
        r.update(icon='application-x-java-archive', action='jar', status='Runs with Java, which downloads the first time (about 60 MB).')
        f.insert(0, ['Type', 'Java app'])
    elif k in ('script', 'elf'):
        r.update(
            icon='application-x-shellscript' if k == 'script' else 'application-x-executable',
            action='script' if k == 'script' else 'elf',
            level='warn',
            status='This runs commands directly on your PC. Only run it if you trust where it came from.',
        )
        f.insert(0, ['Type', 'Script' if k == 'script' else 'Linux program'])
    else:
        r.update(
            level='bad',
            icon='application-octet-stream',
            status='Tern does not recognise this as an app. Try opening it from Files instead.',
        )
    return r


def _mac(r, arch):
    if arch and not any(a.startswith('Intel') for a in arch):
        r.update(
            level='bad',
            status=f"This app is only built for {', '.join(arch)} Macs. PCs need an Intel build. Check the maker's site for an Intel or Universal download.",
        )
        return
    if not shutil.which('darling'):
        r.update(
            level='warn',
            action='macsetup',
            status='Mac apps run through Darling, a separate open-source project that is still early. Command-line tools often work. Most apps with windows do not yet. Set it up once to try.',
        )
    else:
        r.update(
            level='warn',
            action='mac',
            status='Runs through Darling. Command-line tools often work. Many apps with windows do not yet.',
        )


def unpack(p, dest=None):
    name = os.path.splitext(os.path.basename(p))[0]
    dest = dest or os.path.join(MACAPPS, name)
    os.makedirs(dest, exist_ok=True)
    c, o, e = run(['7z', 'x', '-y', '-o' + dest, p], 900)
    apps = [
        os.path.join(d, x)
        for d, ds, _ in os.walk(dest)
        for x in ds
        if x.endswith('.app') and '.app/' not in d + '/'
    ]
    pkgs = [os.path.join(d, x) for d, _, fs in os.walk(dest) for x in fs if x.endswith('.pkg')]
    for a in apps:
        m = a + '/Contents/MacOS'
        if os.path.isdir(m):
            for x in os.listdir(m):
                os.chmod(os.path.join(m, x), 0o755)
    if not apps and not pkgs:
        return {
            'ok': False,
            'msg': 'No app was found inside this image.' if c == 0 else 'This image could not be unpacked.',
            'dir': dest,
        }
    return {'ok': True, 'found': apps + pkgs, 'dir': dest}


def wine_env(space=''):
    e = dict(os.environ, WINEDEBUG='-all')
    if space:
        e['WINEPREFIX'] = os.path.expanduser(
            '~/.local/share/tern/windows/' + re.sub(r'[^A-Za-z0-9_-]', '_', space)[:40]
        )
        os.makedirs(e['WINEPREFIX'], exist_ok=True)
    return e


def run_exe(p, window=False, space=False):
    n = os.path.basename(p)
    low = p.lower()
    c = (
        ['msiexec', '/i', p]
        if low.endswith('.msi')
        else (
            ['cmd', '/c', p]
            if low.endswith(('.bat', '.cmd'))
            else ['start', '/unix', '/wait', p] if low.endswith('.lnk') else [p]
        )
    )
    if window:
        c = ['explorer', '/desktop=Tern,1280x800'] + c
    pre = ['gamemoderun'] if shutil.which('gamemoderun') else []
    P = subprocess.Popen(
        pre + ['wine'] + c,
        cwd=os.path.dirname(p) or '/',
        env=wine_env(os.path.splitext(n)[0] if space else ''),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
        start_new_session=True,
    )
    return P


def add_appimage(p):
    d = os.path.expanduser('~/Applications')
    os.makedirs(d, exist_ok=True)
    t = os.path.join(d, os.path.basename(p))
    if os.path.abspath(p) != t:
        shutil.copy2(p, t)
    os.chmod(t, 0o755)
    name = re.sub(r'\.appimage$', '', os.path.basename(p), flags=re.I)
    icon = 'application-vnd.appimage'
    with tempfile.TemporaryDirectory() as w:
        run([t, '--appimage-extract', '*.desktop'], 60, cwd=w)
        run([t, '--appimage-extract', '.DirIcon'], 60, cwd=w)
        run([t, '--appimage-extract', '*.png'], 60, cwd=w)
        ds = glob.glob(w + '/squashfs-root/*.desktop')
        sec = {}
        if ds:
            sec = dict(
                re.findall(r'^(Name|Categories|Comment)=(.*)$', open(ds[0], errors='replace').read(), re.M)
            )
            name = sec.get('Name', name)
        ic = [
            x
            for x in glob.glob(w + '/squashfs-root/*.png') + [w + '/squashfs-root/.DirIcon']
            if os.path.isfile(x)
        ]
        if ic:
            icon = _icon_out(t)
            shutil.copy(ic[0], icon)
    a = os.path.expanduser('~/.local/share/applications')
    os.makedirs(a, exist_ok=True)
    sid = re.sub(r'[^A-Za-z0-9]+', '-', name).lower()
    open(f'{a}/tern-{sid}.desktop', 'w').write(
        f'[Desktop Entry]\nType=Application\nName={name}\nExec="{t}" %U\nIcon={icon}\nCategories={sec.get("Categories", "Utility;")}\n'
    )
    run(['update-desktop-database', a])
    return name


def darling_debs(progress=lambda *_: None):
    """Fetch Darling's newest packages from its own GitHub releases."""
    rq = urllib.request.Request(
        'https://api.github.com/repos/darlinghq/darling/releases?per_page=8',
        headers={'User-Agent': 'TernOS', 'Accept': 'application/vnd.github+json'},
    )
    rel = json.load(urllib.request.urlopen(rq, timeout=30))
    skip = re.compile(r'dbg|debug|-dev|dkms|arm64|aarch64|source', re.I)
    for r in rel:
        A = [a for a in r.get('assets', []) if not skip.search(a['name'])]
        debs = [a for a in A if a['name'].endswith('.deb')]
        zips = [a for a in A if a['name'].endswith('.zip') and 'deb' in a['name'].lower()]
        for tag in ('noble', '24.04', 'jammy', '22.04', ''):
            s = [a for a in debs if tag in a['name'].lower()]
            if s:
                debs = s
                break
        pick = debs or zips[:1]
        if not pick:
            continue
        d = tempfile.mkdtemp(prefix='darling-')
        out = []
        for n, a in enumerate(pick):
            if not a['browser_download_url'].startswith('https://github.com/darlinghq/darling/'):
                continue
            t = os.path.join(d, os.path.basename(a['name']))
            progress(f"Downloading {n+1} of {len(pick)}: {a['name']}")
            with urllib.request.urlopen(a['browser_download_url'], timeout=60) as s, open(t, 'wb') as f:
                shutil.copyfileobj(s, f)
            if t.endswith('.zip'):
                run(['7z', 'x', '-y', '-o' + d, t], 600)
                out += [
                    x
                    for x in glob.glob(d + '/**/*.deb', recursive=True)
                    if not skip.search(os.path.basename(x))
                ]
            else:
                out.append(t)
        if out:
            return out
    return []


def ios_devices():
    c, o, _ = run(['idevice_id', '-l'], 10)
    r = []
    for u in o.split():
        r.append(
            {'id': u, 'name': run(['ideviceinfo', '-u', u, '-k', 'DeviceName'], 10)[1] or 'iPhone or iPad'}
        )
    return r
