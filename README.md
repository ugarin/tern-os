# Tern OS

A desktop system for the family PC. It is Linux underneath (Ubuntu 24.04), with its own look, its own apps and a Control Panel that tries to answer questions in plain words.

Glass bars and menus that bend the picture behind them, glossy icons, gel buttons, a start-up chime and a proper screen saver. It looks the way computers looked when they were fun, and runs current software underneath.

![Desktop](screenshots/desktop.png)

| | |
| --- | --- |
| ![Control Panel](screenshots/control-panel.png) | ![Control Center](screenshots/control-center.png) |
| ![Downloader](screenshots/downloader.png) | ![Jukebox](screenshots/jukebox.png) |
| ![Dark mode](screenshots/dark.png) | ![Sign in](screenshots/sign-in.png) |

The name is the bird. Arctic terns fly pole to pole every year, and they do it without fuss.

## Try it

Download the `.iso` from [Releases](../../releases).

**In a virtual machine.** The safest way to look around. In VirtualBox make a new machine of type *Ubuntu (64-bit)* with 4 GB of memory, 2 processors and 128 MB of video memory, and turn 3D acceleration on.

**On a real PC.** Write the file to a USB stick of 8 GB or more with Rufus or balenaEtcher (the stick gets erased) and start the PC from it. Nothing on the PC changes until you open *Install Tern OS*. Back up before you install, because installing can erase a disk.

You need a 64-bit PC with 2 GB of memory (4 is better) and 16 GB of storage.

## Which app files open

| File | What happens |
| --- | --- |
| `.exe` `.msi` | Runs through Wine. Most apps and plenty of games work. Anything with kernel anti-cheat or its own driver does not. |
| `.deb` `.rpm` `.AppImage` `.flatpak` `.jar` `.sh` | Installs or runs |
| `.app` `.dmg` `.pkg` | Unpacks. Running needs Darling, which is young: command-line tools mostly work, windowed apps mostly don't, Apple Silicon apps never do. |
| `.ipa` | **Does not run.** iPhone apps need an iPhone. You can look inside one, or install it on a connected device if it is signed for that device. |
| `.apk` | Installs on a connected Android phone. Does not run on the PC. |

**Downloader** fetches any of these. Paste a link, or search for an app by name: it looks through GitHub releases and F-Droid, where developers publish their own files. It pauses, resumes and checks the checksum when the developer gives one.

## What's in it

- A dock, a centred taskbar or a classic one. Light and dark. Liquid glass with a clear-to-tinted slider, or jelly, brushed metal or solid.
- Widgets for the desktop, the bar and the lock screen
- Control Center with volume, brightness, Wi-Fi, focus and the rest
- Control Panel: Wi-Fi, hotspot and VPN, Bluetooth, sound per app, displays, battery, updates and drivers, backup, accessibility, and a page that fixes the usual problems
- Accounts for everyone, a guest account that wipes itself, and screen-time limits for kids
- Maps, Weather, Calendar, Notes, Camera, Voice Memos, TV, Toolbox
- Firefox, Thunderbird, LibreOffice, VLC and a terminal
- A skinnable jukebox with an equaliser, disc burning, solitaire, minesweeper, falling blocks and pinball
- Sixteen screen savers, pipes and flying toasters included
- Lighter effects on slow PCs, picked automatically

## About AI

Nothing here uses AI by itself. Firefox's AI features start switched off. There is a Claude entry in the Start menu that installs nothing until you click it, and one switch in Control Panel, under *Apps and defaults*, hides it.

## Known gaps

It has been tested in virtual machines, not on a wide range of real hardware. If Wi-Fi, sound or graphics misbehave on your PC, please [open an issue](../../issues) and say which model it is. *About* in Control Panel has the details.

## Build it

On Ubuntu 24.04:

    sudo ./build.sh 1.1

It takes an hour or so and about 30 GB of disk. The *Build Tern OS* workflow under Actions does the same.

| Folder | |
| --- | --- |
| `src/apps` | The apps. Python for the logic, QML for the windows. |
| `src/plasma` | Dock, start menu, Control Center, widgets |
| `src/native` | Window frames and the glass effect, in C++ |
| `src/art` | Scripts that draw the icons, wallpapers and panel theme |
| `src/system` | Installer, boot screens, sign-in screen and the helper that runs admin tasks |

## Licence

GPL-3.0-or-later for the code and the artwork here. The system is built on Ubuntu, KDE Plasma, Wine, LibreOffice, VLC and many more projects, each under its own licence. Map data © OpenStreetMap contributors, weather from Open-Meteo.com. Tern OS is independent and has no ties to the companies whose file formats it opens.
