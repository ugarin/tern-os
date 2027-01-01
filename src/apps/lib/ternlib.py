"""Shared bits for Tern OS apps (PyQt5 + QML)."""

import json, os, subprocess, sys, threading, configparser
from PyQt5.QtCore import QObject, QUrl, pyqtSignal, pyqtSlot, pyqtProperty, Qt, QCoreApplication
from PyQt5.QtGui import QGuiApplication, QIcon
from PyQt5.QtQml import QQmlApplicationEngine
from PyQt5.QtQuick import QQuickImageProvider
from PyQt5.QtCore import QSize
from PyQt5.QtWidgets import QApplication

SHARE = os.environ.get('TERN_SHARE', '/usr/share/tern')
CONF = os.path.expanduser('~/.config/tern')


class IconProvider(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, name, size):
        s = size if size.isValid() and size.width() > 0 else QSize(64, 64)
        if name.startswith('/'):
            pm = QIcon(name).pixmap(s)
        else:
            pm = QIcon.fromTheme(name.split('?')[0], QIcon.fromTheme('application-x-executable')).pixmap(s)
        return pm, pm.size()


def run(cmd, timeout=60, **kw):
    try:
        p = subprocess.run(
            cmd, shell=isinstance(cmd, str), capture_output=True, text=True, timeout=timeout, **kw
        )
        return p.returncode, p.stdout.strip(), p.stderr.strip()
    except subprocess.TimeoutExpired:
        return 124, '', 'It took too long and was stopped.'
    except FileNotFoundError:
        return 127, '', 'Missing program: ' + (cmd.split()[0] if isinstance(cmd, str) else cmd[0])


def spawn(cmd):
    try:
        subprocess.Popen(
            cmd,
            shell=isinstance(cmd, str),
            start_new_session=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        return True
    except OSError:
        return False


def load(name, default):
    try:
        return json.load(open(f'{CONF}/{name}'))
    except Exception:
        return default


def save(name, data):
    os.makedirs(CONF, exist_ok=True)
    tmp = f'{CONF}/.{name}.tmp'
    with open(tmp, 'w') as f:
        json.dump(data, f, indent=1)
    os.replace(tmp, f'{CONF}/{name}')


def kread(file, group, key, default=''):
    c = ['kreadconfig5', '--file', file]
    for g in ([group] if isinstance(group, str) else group):
        c += ['--group', g]
    return run(c + ['--key', key, '--default', str(default)])[1]


def kwrite(file, group, key, value):
    c = ['kwriteconfig5', '--file', file]
    for g in ([group] if isinstance(group, str) else group):
        c += ['--group', g]
    v = str(value).lower() if isinstance(value, bool) else str(value)
    return run(c + ['--key', key, '--', v] if v.startswith('-') else c + ['--key', key, v])[0] == 0


UA = 'TernOS/1.0 (+https://github.com/ugarin/tern-os)'


def fetch(url, timeout=15):
    """GET JSON. TERN_MOCK=http://host points every request at a test server."""
    import urllib.request

    m = os.environ.get('TERN_MOCK')
    if m:
        url = m + '/' + url.split('://', 1)[1]
    return json.load(
        urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': UA}), timeout=timeout)
    )


class Backend(QObject):
    """Base class: run slow work off the UI thread, deliver results as signals."""

    done = pyqtSignal(str, 'QVariant')
    themeChanged = pyqtSignal()

    def __init__(self, argv=()):
        super().__init__()
        self.argv = list(argv)

    def work(self, tag, fn, *a):
        def go():
            try:
                r = fn(*a)
            except Exception as e:
                r = {'ok': False, 'msg': str(e)}
            try:
                self.done.emit(tag, r)
            except RuntimeError:
                pass

        threading.Thread(target=go, daemon=True).start()

    @pyqtProperty(bool, notify=themeChanged)
    def dark(self):
        return QApplication.palette().window().color().lightness() < 128

    @pyqtProperty(bool, constant=True)
    def motion(self):
        return load('performance.json', {}).get('applied') != 'light'

    @pyqtProperty(str, notify=themeChanged)
    def accent(self):
        return QApplication.palette().highlight().color().name()

    @pyqtSlot(str)
    def open(self, what):
        spawn(['xdg-open', what])

    @pyqtSlot(str)
    def launch(self, cmd):
        spawn(cmd)

    @pyqtSlot(str, result=str)
    def local(self, url):
        return QUrl(url).toLocalFile() if url.startswith('file:') else url


def start(backend_cls, qml, title, icon, argv=None, app_id=None, setup=None):
    QCoreApplication.setAttribute(Qt.AA_EnableHighDpiScaling)
    QCoreApplication.setAttribute(Qt.AA_UseHighDpiPixmaps)
    os.environ['QT_QUICK_CONTROLS_STYLE'] = 'Fusion'
    app = QApplication(sys.argv[:1])
    app.setOrganizationName('tern')
    app.setOrganizationDomain('tern.local')
    app.setApplicationName(title)
    app.setApplicationDisplayName(title)
    if app_id:
        app.setDesktopFileName(app_id)
    app.setWindowIcon(QIcon.fromTheme(icon))
    app.setQuitOnLastWindowClosed(True)
    be = backend_cls(argv if argv is not None else sys.argv[1:])
    app.paletteChanged.connect(lambda *_: be.themeChanged.emit())
    if setup:
        setup(be)
    e = QQmlApplicationEngine()
    e.addImageProvider('icon', IconProvider())
    e.addImportPath(f'{SHARE}/apps/qml')
    e.rootContext().setContextProperty('be', be)
    e.load(QUrl.fromLocalFile(f'{SHARE}/apps/qml/{qml}'))
    if not e.rootObjects():
        sys.exit(1)
    be.engine = e
    sys.exit(app.exec_())
