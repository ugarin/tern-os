# Tern OS

A Linux desktop with a glass look, easy to use, that opens app files from other systems.

![Desktop](screenshots/desktop.png)

![Control Center in dark mode](screenshots/dark-control-center.png)

![Sign-in screen](screenshots/sign-in.png)

## Try it

1. Download the `.iso` from [Releases](../../releases).
2. **Safest:** open it in VirtualBox. New machine, type *Ubuntu (64-bit)*, 4 GB memory or more, 2 or more processors, 128 MB video memory, 3D acceleration on.
3. **On a real PC:** write it to a USB stick (8 GB or bigger, it gets erased) and start the PC from it. Nothing changes on the PC until you open *Install Tern OS*. Back up first: installing can erase a disk.

Needs a 64-bit PC, 2 GB of memory (4 GB is better) and 16 GB of storage.

## What opens

| File | What happens |
| --- | --- |
| `.exe` `.msi` | Runs through Wine. Most apps and many games work. Kernel anti-cheat and driver-level software do not. |
| `.deb` `.rpm` `.AppImage` `.flatpak` `.jar` `.sh` | Installs or runs natively |
| `.app` `.dmg` `.pkg` | Unpacks. Running needs Darling, an early project that handles command-line tools and few windowed apps. Apple Silicon-only apps cannot run. |
| `.ipa` | **Cannot run.** Can be inspected, unpacked, or installed on a connected iPhone or iPad if it is signed for that device |
| `.apk` | Installs on a connected Android phone |

## Inside

- Dock, centred taskbar or classic taskbar. Three materials, light and dark, eight accents.
- Control Center, and widgets for the desktop, bar and lock screen
- Control Panel, separate accounts for the family, and a guest account that wipes itself
- Maps, Weather, Calendar, Notes, Camera, Voice Memos, TV, Toolbox, office apps, Terminal
- Automatic performance modes, so slow PCs get the same design with lighter effects

## Build it yourself

On Ubuntu 24.04: `sudo ./build.sh 1.0`. Or run the *Build Tern OS* workflow under Actions.

## Credits and licence

Tern OS code and artwork are GPL-3.0-or-later. Built on Ubuntu, KDE Plasma, Wine, LibreOffice, VLC and many other open-source projects under their own licences. Map data © OpenStreetMap contributors. Weather data by Open-Meteo.com. An independent project, not affiliated with any of the companies whose file formats it opens.
