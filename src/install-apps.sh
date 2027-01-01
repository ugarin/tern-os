#!/bin/bash
set -e
S=$(dirname "$(readlink -f "$0")")
R=$1
A=$R/usr/share/applications
mkdir -p $R/usr/share/tern/apps
rm -rf $R/usr/share/tern/apps/*
cp -r $S/apps/{lib,qml} $R/usr/share/tern/apps/
rm -rf $R/usr/share/tern/apps/lib/__pycache__
install -m755 $S/apps/bin/* $R/usr/bin/
install -Dm755 $S/system/tern-admin $R/usr/libexec/tern-admin
d() { # id name comment icon exec categories extra
  printf '[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nIcon=%s\nExec=%s\nCategories=%s\nTerminal=false\nStartupNotify=true\n%b' "$2" "$3" "$4" "$5" "$6" "$7" > $A/$1.desktop
}
d tern-settings "Control Panel" "Appearance, users, devices, updates and everything else" tern-settings "tern-settings" "Settings;System;" "StartupWMClass=Control Panel\nKeywords=settings;control;users;wifi;theme;wallpaper;\nActions=users;look;\n\n[Desktop Action users]\nName=Family and users\nExec=tern-settings users\n\n[Desktop Action look]\nName=Appearance\nExec=tern-settings look\n"
d tern-run "App Runner" "Opens app files made for other systems" tern-run "tern-run %f" "System;Utility;" "MimeType=application/x-ms-dos-executable;application/vnd.microsoft.portable-executable;application/x-dosexec;application/x-msdownload;application/x-msi;application/x-ms-shortcut;application/x-bat;application/x-apple-diskimage;application/x-tern-pkg;application/x-tern-ipa;application/vnd.android.package-archive;application/vnd.debian.binary-package;application/x-deb;application/x-rpm;application/vnd.appimage;application/x-iso9660-appimage;application/vnd.flatpak.ref;application/vnd.flatpak;application/x-java-archive;application/x-mach-binary;\nKeywords=exe;msi;app;dmg;ipa;apk;deb;rpm;appimage;wine;\n"
d tern-get "Downloader" "Finds and downloads app files: exe, apk, deb, AppImage, dmg and more" tern-get "tern-get %u" "Network;Utility;" "Keywords=download;apk;exe;installer;github;\n"
d tern-toolbox "Toolbox" "Convert files, copy text from the screen, QR codes, duplicates" tern-toolbox "tern-toolbox" "Utility;" "Keywords=convert;ocr;qr;duplicate;color;awake;\n"
d tern-maps Maps "Search places and get directions" tern-maps "tern-maps" "Utility;" "Keywords=map;directions;navigation;route;\n"
d tern-weather Weather "Forecast for your cities" tern-weather "tern-weather" "Utility;" "Keywords=forecast;rain;temperature;\n"
d tern-calendar Calendar "Events and reminders" tern-calendar "tern-calendar" "Office;" "Keywords=events;reminders;todo;\n"
d tern-notes Notes "Notes and checklists" tern-notes "tern-notes" "Office;" "Keywords=memo;checklist;todo;\n"
d tern-tv TV "USB TV tuner, your own videos and free cartoons" tern-tv "tern-tv" "AudioVideo;Video;" "Keywords=television;channels;cartoons;dvb;iptv;m3u;\n"
d tern-camera Camera "Photos and videos with live filters" camera "tern-camera" "AudioVideo;" "Keywords=webcam;photo;selfie;\n"
d tern-recorder "Voice Memos" "Record your voice" tern-recorder "tern-recorder" "AudioVideo;" "Keywords=microphone;record;audio;\n"
d tern-claude Claude "Opens the Claude app or website" tern-claude "tern-claude" "Utility;Office;" "Keywords=ai;assistant;chat;\n"
d tern-welcome "Welcome" "A quick start for Tern OS" tern-welcome "tern-welcome" "System;" ""
d tern-install "Install Tern OS" "Put Tern OS on this PC" tern-install "tern-install" "System;" ""
# friendlier names for the bundled apps, same programs underneath
rename() {
  f=$A/$1.desktop
  [ -f $f ] || return 0
  python3 - "$f" "$2" "$3" << 'P'
import re,sys
f,n,i=sys.argv[1:4]; s=open(f).read(); h,sep,t=s.partition('\n[Desktop Action')
h=re.sub(r'^Name(\[[^\]]*\])?=.*\n','',h,flags=re.M); h=h.replace('[Desktop Entry]\n',f'[Desktop Entry]\nName={n}\n',1)
h=re.sub(r'^(GenericName|Comment|X-GNOME-FullName)(\[[^\]]*\])?=.*\n','',h,flags=re.M)
if i: h=re.sub(r'^Icon=.*$',f'Icon={i}',h,flags=re.M)
open(f,'w').write(h+sep+t)
P
}
rename org.kde.dolphin Files
rename org.kde.konsole Terminal
rename org.kde.discover "App Store"
rename org.kde.gwenview Photos
rename org.kde.elisa Music
rename vlc "Video Player"
rename org.kde.kcalc Calculator
rename org.kde.kate "Text Editor"
rename org.kde.kolourpaint Paint
rename org.kde.spectacle Screenshot
rename org.kde.okular "PDF Reader"
rename org.kde.ark "Zip Files"
rename org.kde.kclock Clock
rename org.kde.partitionmanager Disks
rename org.kde.filelight "Disk Map"
rename timeshift-gtk "Restore Points" timeshift
rename org.kde.kdeconnect.app "Phone Link"
rename org.kde.kdeconnect.sms "Phone Messages" tern-chat
rename org.kde.plasma-systemmonitor "Task Manager" utilities-system-monitor
rename simplescreenrecorder "Screen Recorder" simplescreenrecorder
rename org.kde.skanlite Scanner
rename org.keepassxc.KeePassXC "Password Safe"
rename org.kde.kfind "Find Files"
rename org.kde.ksystemlog "System Logs"
rename firefox Firefox
rename thunderbird Mail
rename libreoffice-writer Writer
rename libreoffice-calc Spreadsheets
rename libreoffice-impress Presentations
rename libreoffice-startcenter "Office"
rename libreoffice-draw Draw
rename org.qbittorrent.qBittorrent Torrents
rename systemsettings "Advanced Settings"
rename winetricks "App Extras" winetricks
rename htop "Process List" utilities-system-monitor
rename org.gnome.DejaDup Backup
rename org.gnome.DiskUtility "Disk Health"
rename org.kde.krdc "Remote Desktop"
rename org.kde.krfb "Screen Sharing"
rename org.kde.kmag Magnifier
rename onboard "On-Screen Keyboard"
rename org.kde.kpat Solitaire
rename org.kde.kmines Minesweeper
rename org.kde.kblocks "Falling Blocks"
rename pinball Pinball pinball
rename audacious Jukebox audacious
rename org.kde.k3b "Burn a Disc" k3b
hide() {
  for x in "$@"; do [ -f $A/$x.desktop ] && ! grep -q '^NoDisplay=true' $A/$x.desktop && sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' $A/$x.desktop; done
  true
}
hide timekpr-admin timekpr-admin-su onboard-settings org.kde.kdeconnect.nonplasma org.kde.kamoso calamares display-im6.q16 kvantummanager openjdk-21-java org.kde.kinfocenter org.kde.klipper org.kde.kwalletmanager5 org.kde.kfontview org.kde.plasma.emojier org.kde.kdeconnect-settings org.kde.systemmonitor python3.12 kdesystemsettings org.kde.keditfiletype org.kde.ConfigurePrinter htop libreoffice-startcenter org.kde.gwenview_importer system-config-printer org.kde.kuserfeedback-console
# file types + right-click entry for .app folders
mkdir -p $R/usr/share/mime/packages
cat > $R/usr/share/mime/packages/tern.xml << 'X'
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
 <mime-type type="application/x-tern-ipa"><comment>iPhone app</comment><icon name="application-x-tern-ipa"/><glob pattern="*.ipa" weight="90"/></mime-type>
 <mime-type type="application/x-tern-pkg"><comment>Mac installer</comment><icon name="application-x-tern-pkg"/><glob pattern="*.pkg" weight="90"/></mime-type>
</mime-info>
X
mkdir -p $R/usr/share/kio/servicemenus
printf '[Desktop Entry]\nType=Service\nMimeType=inode/directory;application/octet-stream;\nActions=ternrun;\n\n[Desktop Action ternrun]\nName=Open with App Runner\nIcon=tern-run\nExec=tern-run %%f\n' > $R/usr/share/kio/servicemenus/tern-run.desktop
chmod 755 $R/usr/share/kio/servicemenus/tern-run.desktop
cat > $R/etc/xdg/mimeapps.list << 'X'
[Default Applications]
text/html=firefox.desktop
application/xhtml+xml=firefox.desktop
x-scheme-handler/http=firefox.desktop
x-scheme-handler/https=firefox.desktop
x-scheme-handler/about=firefox.desktop
x-scheme-handler/unknown=firefox.desktop
x-scheme-handler/mailto=thunderbird.desktop
application/pdf=org.kde.okular.desktop
inode/directory=org.kde.dolphin.desktop
text/plain=org.kde.kate.desktop
image/png=org.kde.gwenview.desktop
image/jpeg=org.kde.gwenview.desktop
image/webp=org.kde.gwenview.desktop
image/gif=org.kde.gwenview.desktop
image/svg+xml=org.kde.gwenview.desktop
video/mp4=vlc.desktop
video/x-matroska=vlc.desktop
video/webm=vlc.desktop
audio/mpeg=audacious.desktop
audio/x-wav=audacious.desktop
audio/ogg=audacious.desktop
audio/flac=audacious.desktop
application/zip=org.kde.ark.desktop
application/x-ms-dos-executable=tern-run.desktop
application/vnd.microsoft.portable-executable=tern-run.desktop
application/x-dosexec=tern-run.desktop
application/x-msdownload=tern-run.desktop
application/x-msi=tern-run.desktop
application/x-ms-shortcut=tern-run.desktop
application/x-bat=tern-run.desktop
application/x-apple-diskimage=tern-run.desktop
application/x-tern-pkg=tern-run.desktop
application/x-tern-ipa=tern-run.desktop
application/vnd.android.package-archive=tern-run.desktop
application/vnd.debian.binary-package=tern-run.desktop
application/x-deb=tern-run.desktop
application/x-rpm=tern-run.desktop
application/vnd.appimage=tern-run.desktop
application/x-iso9660-appimage=tern-run.desktop
application/vnd.flatpak.ref=tern-run.desktop
application/vnd.flatpak=tern-run.desktop
application/x-java-archive=tern-run.desktop
X
cp $R/etc/xdg/mimeapps.list $A/mimeapps.list
mkdir -p $R/etc/xdg/autostart
printf '[Desktop Entry]\nType=Application\nName=Tern performance\nExec=tern-performance --login\nX-KDE-autostart-phase=2\nNoDisplay=true\n' > $R/etc/xdg/autostart/tern-performance.desktop
for x in "chime|tern-chime" "screen saver|tern-saver --watch"; do
  printf '[Desktop Entry]\nType=Application\nName=Tern %s\nExec=%s\nNoDisplay=true\n' "${x%|*}" "${x#*|}" > "$R/etc/xdg/autostart/tern-$(echo "${x%|*}" | tr -d ' ').desktop"
done
printf '[Desktop Entry]\nType=Application\nName=Tern updates\nExec=tern-updates\nNoDisplay=true\n' > $R/etc/xdg/autostart/tern-updates.desktop
printf '[Desktop Entry]\nType=Application\nName=Tern reminders\nExec=tern-calendar --reminders\nNoDisplay=true\n' > $R/etc/xdg/autostart/tern-reminders.desktop
mkdir -p $R/etc/xdg/plasma-workspace/env
cp $S/xdg/tern-scale.sh.head $R/etc/xdg/plasma-workspace/env/tern-scale.sh
printf '[Desktop Entry]\nType=Application\nName=Tern welcome\nIcon=tern-welcome\nExec=tern-welcome --login\nNoDisplay=true\n' > $R/etc/xdg/autostart/tern-welcome.desktop
chroot $R update-mime-database /usr/share/mime
chroot $R update-desktop-database -q
