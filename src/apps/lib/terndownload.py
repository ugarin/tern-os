"""Finds app files and downloads them. No window code here.

Two places are searched, both published by the people who make the apps:
GitHub releases (.exe, .msi, .deb, .AppImage, .dmg, .apk …) and F-Droid (.apk).
Any other link can be pasted in.
"""
import hashlib
import html
import os
import re
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

from ternlib import UA, fetch, load, save

FORMATS = {
    'windows': ('.exe', '.msi', '.msix', '.appx', '.bat'),
    'android': ('.apk', '.xapk', '.apks', '.aab'),
    'linux': ('.deb', '.rpm', '.appimage', '.flatpak', '.flatpakref', '.snap', '.run', '.sh'),
    'mac': ('.dmg', '.pkg', '.app.zip'),
    'iphone': ('.ipa',),
    'other': ('.zip', '.7z', '.rar', '.tar.gz', '.tgz', '.tar.xz', '.tar.zst', '.jar', '.iso', '.img'),
}
SKIP = re.compile(r'\.(sha\d+|sha\d+sum|md5|asc|sig|sigstore|minisig|blockmap|yml|yaml|json|txt|zsync|pdb|delta|nupkg|intoto.*)$|debug|symbols|source', re.I)
LATER = '.part'         # unfinished downloads end in this
CHUNK = 1 << 17


def real(url):
    """Tests point every request at a local server."""
    mock = os.environ.get('TERN_MOCK')
    return mock + '/' + url.split('://', 1)[1] if mock else url


def platform(name):
    low = name.lower()
    for system, endings in FORMATS.items():
        if low.endswith(endings):
            return system
    return ''


def human(size):
    for unit in ('bytes', 'KB', 'MB', 'GB'):
        if size < 1000 or unit == 'GB':
            return f'{size:.0f} {unit}' if unit in ('bytes', 'KB') else f'{size:.1f} {unit}'
        size /= 1000


# -- searching -------------------------------------------------------------
def search(words, system):
    """Apps matching the words. system: all, windows, android, linux or mac."""
    found, problems = [], []
    if system in ('all', 'android'):
        try:
            answer = fetch('https://search.f-droid.org/api/search_apps?q=' + urllib.parse.quote(words))
            for app in answer.get('apps', [])[:8]:
                package = app['url'].rstrip('/').rsplit('/', 1)[-1]
                found.append({'id': 'fdroid:' + package, 'name': app['name'], 'about': app.get('summary', ''),
                              'from': 'F-Droid', 'stars': -1})
        except (OSError, ValueError, KeyError):
            problems.append('F-Droid')
    try:
        query = urllib.parse.urlencode({'q': words + ' in:name,description', 'per_page': 14})
        answer = fetch('https://api.github.com/search/repositories?' + query)
        for repo in answer.get('items', []):
            found.append({'id': 'github:' + repo['full_name'], 'name': repo['name'], 'about': repo.get('description') or '',
                          'from': 'GitHub, ' + repo['owner']['login'], 'stars': repo['stargazers_count']})
    except urllib.error.HTTPError as error:
        problems.append('GitHub (too many searches, wait a minute)' if error.code in (403, 429) else 'GitHub')
    except (OSError, ValueError, KeyError):
        problems.append('GitHub')
    return {'ok': True, 'apps': found, 'problems': problems}


def files(app, system):
    """Everything one app offers for download, newest version only."""
    source, name = app.split(':', 1)
    out = github_files(name) if source == 'github' else fdroid_files(name)
    if system != 'all':
        out['files'] = [f for f in out['files'] if f['system'] in (system, 'other')]
    return out


def github_files(repo):
    if not re.fullmatch(r'[\w.-]+/[\w.-]+', repo):
        raise ValueError('That is not a project name.')
    try:
        release = fetch(f'https://api.github.com/repos/{repo}/releases/latest')
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return {'version': '', 'page': 'https://github.com/' + repo, 'files': []}
        raise
    rows = []
    for asset in release.get('assets', []):
        kind = platform(asset['name'])
        if kind and not SKIP.search(asset['name']):
            rows.append({'name': asset['name'], 'url': asset['browser_download_url'], 'size': human(asset['size']),
                         'system': kind, 'note': chip(asset['name']),
                         'sha': (asset.get('digest') or '').replace('sha256:', '')})
    order = list(FORMATS)
    rows.sort(key=lambda r: (order.index(r['system']), {'For most PCs': 0, '': 1, '32-bit': 2}.get(r['note'], 3), r['name'].lower()))
    return {'version': release.get('tag_name', ''), 'page': release.get('html_url', ''), 'files': rows}


def chip(name):
    low = name.lower()
    if re.search(r'arm64|aarch64', low):
        return 'ARM chips only'
    if re.search(r'armv7|armhf|armeabi', low):
        return 'Old ARM chips only'
    if re.search(r'(?<!x86_)(x86|i[36]86|win32|ia32)(?!_64)', low):
        return '32-bit'
    if re.search(r'x64|x86_64|amd64|win64', low):
        return 'For most PCs'
    return ''


PHONES = {'arm64-v8a': 'Most phones since 2016', 'armeabi-v7a': 'Older phones', 'x86_64': 'Emulators', 'x86': 'Old emulators'}


def fdroid_files(package):
    if not re.fullmatch(r'[\w.]+', package):
        raise ValueError('That is not an app name.')
    info = fetch('https://f-droid.org/api/v1/packages/' + package)
    newest = next((p['versionName'] for p in info['packages'] if p['versionCode'] == info['suggestedVersionCode']),
                  info['packages'][0]['versionName'])
    page = 'https://f-droid.org/en/packages/' + package + '/'
    chips = {}
    try:        # only the web page says which chip each file is for
        request = urllib.request.Request(real(page), headers={'User-Agent': UA})
        text = urllib.request.urlopen(request, timeout=15).read().decode('utf-8', 'replace')
        for block in re.split(r'(?=<li[^>]*package-version)', text):
            code = re.search(r'_(\d+)\.apk', block)
            kinds = re.findall(r'package-nativecode[^>]*>\s*([\w-]+)', block)
            if code and kinds:
                chips[int(code[1])] = kinds
    except (OSError, ValueError):
        pass
    rows = []
    for p in info['packages']:
        if p['versionName'] != newest:
            continue
        kinds = chips.get(p['versionCode'], [])
        note = ', '.join(PHONES.get(k, k) for k in kinds) if 0 < len(kinds) < 3 else 'Any phone' if len(kinds) >= 3 else ''
        rows.append({'name': f"{package}_{p['versionCode']}.apk", 'url': f"https://f-droid.org/repo/{package}_{p['versionCode']}.apk",
                     'size': '', 'system': 'android', 'note': note, 'sha': ''})
    rows.sort(key=lambda r: list(PHONES.values()).index(r['note']) if r['note'] in PHONES.values() else -1)
    return {'version': newest, 'page': page, 'files': rows}


# -- downloading -----------------------------------------------------------
def clean(name):
    """A file name that is safe to create, whatever the server suggested."""
    name = html.unescape(urllib.parse.unquote(name)).replace('\\', '/').rsplit('/', 1)[-1]
    name = re.sub(r'[\x00-\x1f<>:"|?*]', '_', name).strip(' .')
    return name[:180] or 'download'


def free_path(folder, name):
    stem, dot, end = name.partition('.')
    path, n = os.path.join(folder, name), 2
    while os.path.exists(path) or os.path.exists(path + LATER):
        path = os.path.join(folder, f'{stem} ({n}){dot}{end}')
        n += 1
    return path


class Job:
    """One download. Survives pauses, and picks up where it stopped."""

    def __init__(self, url, folder, name='', sha=''):
        parts = urllib.parse.urlsplit(url)
        if parts.scheme not in ('http', 'https') or not parts.hostname:
            raise ValueError('That is not a web address. It has to start with https://')
        self.id = hashlib.sha1(f'{url}{time.time()}'.encode()).hexdigest()[:10]
        self.url, self.host, self.sha = url, parts.hostname, sha.lower()
        self.folder, self.name = folder, clean(name or parts.path)
        self.path = ''
        self.done, self.total, self.speed = 0, 0, 0
        self.state, self.problem, self.hash = 'waiting', '', ''
        self.stop = threading.Event()

    def start(self):
        self.stop.clear()
        self.state, self.problem = 'running', ''
        threading.Thread(target=self.run, daemon=True).start()

    def run(self):
        for attempt in range(4):
            try:
                self.pull()
                return
            except urllib.error.HTTPError as error:
                reasons = {404: 'The file is not there any more.', 403: 'The site does not allow this download.',
                           401: 'The site wants you to sign in. Download it in Firefox instead.'}
                self.fail(reasons.get(error.code, f'The site answered with error {error.code}.'))
                return
            except ValueError as error:
                self.fail(str(error))
                return
            except OSError as error:
                if getattr(error, 'errno', 0) == 28:
                    self.fail('The disk is full.')
                    return
                if self.stop.wait(2 * (attempt + 1)):
                    return
        self.fail('The connection keeps dropping. Press Resume to try again.')

    def fail(self, why):
        self.state, self.problem, self.speed = 'failed', why, 0

    def pull(self):
        have = os.path.getsize(self.path + LATER) if self.path and os.path.exists(self.path + LATER) else 0
        headers = {'User-Agent': UA, 'Accept-Encoding': 'identity'}
        if have:
            headers['Range'] = f'bytes={have}-'
        with urllib.request.urlopen(urllib.request.Request(real(self.url), headers=headers), timeout=30) as answer:
            if have and answer.status != 206:
                have = 0            # this server cannot resume, so start over
            if not self.path:
                given = re.search(r"filename\*?=(?:UTF-8'')?\"?([^\";]+)", answer.headers.get('Content-Disposition', ''))
                final = urllib.parse.urlsplit(answer.geturl()).path
                name = clean(given[1]) if given else self.name if platform(self.name) else clean(final)
                if answer.headers.get_content_type() == 'text/html' and not name.lower().endswith(('.html', '.htm')):
                    raise ValueError('That link opens a web page, not a file. Open it in Firefox and copy the download link.')
                os.makedirs(self.folder, exist_ok=True)
                self.path = free_path(self.folder, name)
                self.name = os.path.basename(self.path)
            self.total = have + int(answer.headers.get('Content-Length') or 0)
            self.done = have
            began, mark = time.time(), have
            with open(self.path + LATER, 'ab' if have else 'wb') as out:
                while True:
                    if self.stop.is_set():
                        self.speed = 0
                        return
                    block = answer.read(CHUNK)
                    if not block:
                        break
                    out.write(block)
                    self.done += len(block)
                    if time.time() - began > 1:
                        self.speed = (self.done - mark) / (time.time() - began)
                        began, mark = time.time(), self.done
        if self.total and self.done < self.total:
            raise OSError('cut short')
        self.state = 'checking'
        digest = hashlib.sha256()
        with open(self.path + LATER, 'rb') as f:
            while block := f.read(1 << 20):
                digest.update(block)
        self.hash = digest.hexdigest()
        if self.sha and self.sha != self.hash:
            os.unlink(self.path + LATER)
            self.path = ''
            raise ValueError('The file did not match its checksum, so it was deleted. Try again.')
        os.replace(self.path + LATER, self.path)
        self.state, self.speed = 'done', 0

    def pause(self):
        self.stop.set()
        self.state, self.speed = 'paused', 0

    def cancel(self):
        self.stop.set()
        self.state = 'gone'
        if self.path and os.path.exists(self.path + LATER):
            os.unlink(self.path + LATER)

    def view(self):
        left = (self.total - self.done) / self.speed if self.speed > 0 and self.total else 0
        if self.state == 'running':
            text = human(self.done) + (f' of {human(self.total)}' if self.total else '')
            if self.speed:
                text += f', {human(self.speed)}/s'
            if left:
                text += f', {int(left // 60)} min left' if left >= 90 else f', {int(left)} s left'
        else:
            text = {'paused': 'Paused at ' + human(self.done), 'done': human(self.done) + ' from ' + self.host,
                    'checking': 'Checking the file', 'waiting': 'Waiting', 'failed': self.problem}.get(self.state, '')
        return {'id': self.id, 'name': self.name, 'state': self.state, 'text': text, 'path': self.path, 'system': platform(self.name),
                'part': self.done / self.total if self.total else 0, 'hash': self.hash, 'checked': bool(self.sha), 'host': self.host}


def history():
    return [h for h in load('downloads.json', []) if os.path.exists(h.get('path', ''))]


def remember(job):
    rows = [h for h in load('downloads.json', []) if h.get('path') != job.path]
    save('downloads.json', ([job.view()] + rows)[:40])
