#!/bin/bash
set -e
S=$(dirname "$(readlink -f "$0")")/system
R=$1
V=${VERSION:-1.0}
T_RULES=$(mktemp)
png() { rsvg-convert -w $2 -h $2 "$1" -o "$3"; }
LOGO=$R/usr/share/icons/Tern/places/scalable/tern-logo.svg
LIGHT=${LOGO%.svg}-light.svg
# identity
rm -f $R/etc/os-release
cat > $R/usr/lib/os-release.tern << X
PRETTY_NAME="Tern OS $V"
NAME="Tern OS"
VERSION_ID="$V"
VERSION="$V"
VERSION_CODENAME=noble
ID=tern
ID_LIKE="ubuntu debian"
HOME_URL="https://github.com/ugarin/tern-os"
SUPPORT_URL="https://github.com/ugarin/tern-os/issues"
BUG_REPORT_URL="https://github.com/ugarin/tern-os/issues"
UBUNTU_CODENAME=noble
LOGO=tern-logo
X
ln -sf ../usr/lib/os-release.tern $R/etc/os-release
printf 'DISTRIB_ID=Tern\nDISTRIB_RELEASE=%s\nDISTRIB_CODENAME=noble\nDISTRIB_DESCRIPTION="Tern OS %s"\n' $V $V > $R/etc/lsb-release
echo "Tern OS $V \\n \\l" > $R/etc/issue
echo "Tern OS $V" > $R/etc/issue.net
echo tern > $R/etc/hostname
printf '127.0.0.1\tlocalhost\n127.0.1.1\ttern\n::1\tlocalhost ip6-localhost ip6-loopback\n' > $R/etc/hosts
rm -f $R/etc/legal
: > $R/etc/legal
touch $R/etc/skel/.hushlogin
# the language packs ask for thirty regional variants, which makes installing slow
for l in en:en_US,en_GB de:de_DE sr:sr_RS hr:hr_HR; do
  f=$R/var/lib/locales/supported.d/${l%%:*}
  [ -f $f ] && grep -E "^($(echo ${l#*:} | tr , '|'))" $f > $f.new; [ -s $f.new ] && mv $f.new $f || rm -f $f.new
done
rm -f $R/etc/update-motd.d/* 2> /dev/null || true
# helpers
install -m755 $S/tern-guest-reset $S/tern-online-setup $S/tern-claude-setup $R/usr/libexec/
install -m755 $S/tern-install $R/usr/bin/tern-install
cat > $R/usr/share/polkit-1/actions/org.tern.admin.policy << 'X'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN" "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
<policyconfig><vendor>Tern OS</vendor><action id="org.tern.admin"><description>Change Tern OS system settings</description><message>An administrator password is needed to change this.</message><icon_name>tern-settings</icon_name>
<defaults><allow_any>no</allow_any><allow_inactive>no</allow_inactive><allow_active>auth_admin_keep</allow_active></defaults><annotate key="org.freedesktop.policykit.exec.path">/usr/libexec/tern-admin</annotate></action></policyconfig>
X
printf '[Unit]\nDescription=Connect Tern OS app sources\nAfter=network-online.target\nWants=network-online.target\nConditionKernelCommandLine=!boot=casper\n\n[Service]\nType=oneshot\nExecStart=/usr/libexec/tern-online-setup\nNice=10\n' > $R/usr/lib/systemd/system/tern-online-setup.service
printf '[Unit]\nDescription=Connect Tern OS app sources when online\nConditionKernelCommandLine=!boot=casper\n\n[Timer]\nOnBootSec=90\nOnUnitActiveSec=10min\n\n[Install]\nWantedBy=timers.target\n' > $R/usr/lib/systemd/system/tern-online-setup.timer
printf '[Unit]\nDescription=Prepare the live session\nBefore=sddm.service display-manager.service\nAfter=local-fs.target\nConditionKernelCommandLine=boot=casper\n\n[Service]\nType=oneshot\nExecStart=/usr/libexec/tern-live\n\n[Install]\nWantedBy=graphical.target\n' > $R/usr/lib/systemd/system/tern-live.service
cat > $R/usr/libexec/tern-live << 'X'
#!/bin/bash
U=tern; id $U >/dev/null 2>&1 || exit 0
for g in family audio video netdev plugdev; do gpasswd -a $U $g; done
mkdir -p /etc/sddm.conf.d; printf "[Autologin]\nUser=$U\nSession=plasma.desktop\nRelogin=false\n" > /etc/sddm.conf.d/10-live.conf
sed -i s/^live=false/live=true/ /usr/share/sddm/themes/tern/theme.conf
echo "$U ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/tern-live; chmod 440 /etc/sudoers.d/tern-live
setfacl -d -m g:family:rwx /home/Shared
D=/home/$U/Desktop; mkdir -p $D; cp /usr/share/applications/tern-install.desktop $D/0-install.desktop; chmod 755 $D/0-install.desktop; chown -R $U: $D
mkdir -p /home/$U/.config; printf '[Wallet]\nEnabled=false\n' > /home/$U/.config/kwalletrc
printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' > /home/$U/.config/kscreenlockerrc; printf '[AC]\nicon=battery-charging\n\n[Battery]\nicon=battery-060\n\n[LowBattery]\nicon=battery-low\n' > /home/$U/.config/powermanagementprofilesrc; chown -R $U: /home/$U/.config
exit 0
X
chmod 755 $R/usr/libexec/tern-live
printf 'export USERNAME="tern"\nexport USERFULLNAME="Tern"\nexport HOST="tern"\nexport BUILD_SYSTEM="Ubuntu"\nexport FLAVOUR="Tern"\n' > $R/etc/casper.conf
# accounts: private homes, shared folder, guest login without password
sed -i -E 's/^#?\s*HOME_MODE.*/HOME_MODE 0700/' $R/etc/login.defs
grep -q '^HOME_MODE' $R/etc/login.defs || echo 'HOME_MODE 0700' >> $R/etc/login.defs
sed -i -E 's/^#?DIR_MODE=.*/DIR_MODE=0700/' $R/etc/adduser.conf 2> /dev/null || true
chroot $R groupadd -f family
chroot $R groupadd -f nopasswdlogin
mkdir -p $R/home/Shared
chroot $R chown root:family /home/Shared
chmod 2770 $R/home/Shared
chroot $R setfacl -d -m g:family:rwx /home/Shared || true
ln -sfn /home/Shared $R/etc/skel/Shared
for x in Desktop Documents Downloads Music Pictures Videos Games; do mkdir -p $R/etc/skel/$x; done
rm -f $R/etc/skel/Desktop/*.desktop
for x in firefox org.kde.dolphin tern-get tern-maps org.kde.gwenview tern-camera tern-tv audacious org.kde.kpat org.kde.discover tern-run tern-toolbox tern-settings; do install -m755 $R/usr/share/applications/$x.desktop $R/etc/skel/Desktop/; done
cp -r $S/../skel/. $R/etc/skel/
printf '[Desktop Entry]\nIcon=folder-games\n' > $R/etc/skel/Games/.directory
sed -i 's/^# auth    sufficient      pam_succeed_if.so user ingroup nopasswdlogin/auth    sufficient      pam_succeed_if.so user ingroup nopasswdlogin/' $R/etc/pam.d/sddm
grep -q tern-guest-reset $R/etc/pam.d/sddm || echo 'session optional        pam_exec.so quiet /usr/libexec/tern-guest-reset' >> $R/etc/pam.d/sddm
# sign-in screen
mkdir -p $R/usr/share/sddm/themes/tern $R/etc/sddm.conf.d
cp $S/sddm/* $R/usr/share/sddm/themes/tern/
printf '[Theme]\nCurrent=tern\nCursorTheme=breeze_cursors\nCursorSize=24\nFont=DejaVu Sans Condensed\n\n[Users]\nMinimumUid=1000\nMaximumUid=59999\nRememberLastUser=true\n\n[General]\nDisplayServer=x11\nInputMethod=\n' > $R/etc/sddm.conf.d/00-tern.conf
echo /usr/bin/sddm > $R/etc/X11/default-display-manager
ln -sf /usr/lib/systemd/system/sddm.service $R/etc/systemd/system/display-manager.service
ln -sf /usr/lib/systemd/system/graphical.target $R/etc/systemd/system/default.target
# boot screens
P=$R/usr/share/plymouth/themes/tern
mkdir -p $P
cp $S/plymouth/* $P/
png $LIGHT 320 $P/logo.png
convert -size 240x6 xc:none -fill '#ffe2a740' -draw 'roundrectangle 0,0 239,5 3,3' $P/track.png
convert -size 240x6 xc:none -fill white -draw 'roundrectangle 0,0 239,5 3,3' $P/bar.png
chroot $R update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/tern/tern.plymouth 200 > /dev/null
chroot $R update-alternatives --set default.plymouth /usr/share/plymouth/themes/tern/tern.plymouth > /dev/null
G=$R/usr/share/grub/themes/tern
mkdir -p $G
cp $S/grub/theme.txt $G/
png $LIGHT 140 $G/logo.png
convert $R/usr/share/wallpapers/TernDeep/contents/images/2560x1600.jpg -resize 1920x1200 -fill '#0b1115' -colorize 45% PNG24:$G/background.png
convert -size 30x46 xc:none -fill '#2b7cd3' -draw 'roundrectangle 0,0 29,45 11,11' /tmp/sel.png
convert /tmp/sel.png -crop 12x46+0+0 +repage PNG32:$G/sel_w.png
convert /tmp/sel.png -crop 4x46+13+0 +repage PNG32:$G/sel_c.png
convert /tmp/sel.png -crop 12x46+18+0 +repage PNG32:$G/sel_e.png
F=$R/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf
rm -f $G/*.pf2
for z in 16 20; do grub-mkfont -s $z -n "DejaVu Sans Condensed" -o $G/face$z.pf2 "$F"; done
cp /usr/share/grub/unicode.pf2 $G/ 2> /dev/null || true
mkdir -p $R/etc/default
cat > $R/etc/default/grub << 'X'
GRUB_DEFAULT=0
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=5
GRUB_DISTRIBUTOR="Tern OS"
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"
GRUB_CMDLINE_LINUX=""
GRUB_THEME=/usr/share/grub/themes/tern/theme.txt
GRUB_GFXMODE=1280x800,1024x768,auto
GRUB_DISABLE_OS_PROBER=false
X
sed -i 's/^    Ubuntu|Kubuntu)/    Ubuntu|Kubuntu|"Tern OS")/' $R/etc/grub.d/10_linux
# installer
rm -rf $R/etc/calamares/modules $R/etc/calamares/branding
mkdir -p $R/etc/calamares/{modules,branding}
mv $R/etc/calamares/fstab.conf /dev/null 2> /dev/null || true
cp $S/calamares/settings.conf $R/etc/calamares/
cp $S/calamares/modules/* $R/etc/calamares/modules/
cp -r $S/calamares/branding $R/etc/calamares/branding/tern
sed -i "s/1\.0/$V/" $R/etc/calamares/branding/tern/branding.desc
cp $S/calamares/mount.conf $S/calamares/fstab.conf $S/calamares/umount.conf $R/etc/calamares/modules/
png $LIGHT 256 $R/etc/calamares/branding/tern/logo.png
convert $R/usr/share/wallpapers/TernFlow/contents/images/2560x1600.jpg -resize 720x450 $R/etc/calamares/branding/tern/welcome.png
# app sources and updates
cat > $R/etc/apt/sources.list << 'X'
# Tern OS is built on Ubuntu 24.04 LTS
X
cat > $R/etc/apt/sources.list.d/ubuntu.sources << 'X'
Types: deb
URIs: http://archive.ubuntu.com/ubuntu
Suites: noble noble-updates
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: http://security.ubuntu.com/ubuntu
Suites: noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

# Thunderbird only (see /etc/apt/preferences.d/tern)
Types: deb
URIs: http://security.ubuntu.com/ubuntu
Suites: jammy-security
Components: main
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
X
cat > $R/etc/apt/preferences.d/tern << 'X'
# Ubuntu's firefox and thunderbird packages only install the snap store. Use the real ones.
Package: firefox
Pin: release o=Ubuntu
Pin-Priority: -1

Package: thunderbird*
Pin: release n=noble
Pin-Priority: -1

Package: thunderbird*
Pin: release a=noble-updates
Pin-Priority: -1

Package: thunderbird*
Pin: release a=noble-security
Pin-Priority: -1

Package: thunderbird*
Pin: release n=jammy
Pin-Priority: 900

Package: *
Pin: release n=jammy
Pin-Priority: -10
X
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\nAPT::Periodic::AutocleanInterval "7";\n' > $R/etc/apt/apt.conf.d/20auto-upgrades
printf 'Unattended-Upgrade::Allowed-Origins { "Ubuntu:noble"; "Ubuntu:noble-security"; "Ubuntu:jammy-security"; };\nUnattended-Upgrade::Origins-Pattern { "origin=packages.mozilla.org"; "site=packages.mozilla.org"; };\nUnattended-Upgrade::Remove-Unused-Kernel-Packages "true";\n' > $R/etc/apt/apt.conf.d/52tern-upgrades
mkdir -p $R/etc/firefox/policies
cp $S/firefox-policies.json $R/etc/firefox/policies/policies.json
# firmware for servers and ARM boards is left out to keep the download smaller
FW="mellanox mrvl/prestera netronome dpaa2 qed cxgb4 liquidio bnx2x"
for x in $FW; do
  rm -rf $R/usr/lib/firmware/$x
  echo "path-exclude=/usr/lib/firmware/$x/*"
done > $R/etc/dpkg/dpkg.cfg.d/tern-firmware
# an older copy of the same graphics firmware; this kernel uses the newer one
find $R/usr/lib/firmware/nvidia -name 'gsp-535*' -delete 2> /dev/null || true
echo 'path-exclude=/usr/lib/firmware/nvidia/*/gsp/gsp-535*' >> $R/etc/dpkg/dpkg.cfg.d/tern-firmware
# translations: keep the languages Control Panel offers, plus the big ones
KEEP='en en_GB en_US sr sr@latin sr@Latn sr@ijekavian sr@ijekavianlatin hr bs sl mk de fr es it pt pt_BR pt_PT pl cs sk hu ro bg el tr ru uk nl sv da nb nn no fi zh_CN zh_TW zh_Hans ja ko ar he hi'
for l in $R/usr/share/locale/*/; do
  l=$(basename $l)
  case " $KEEP " in *" $l "*) ;; *) rm -rf $R/usr/share/locale/$l && echo "path-exclude=/usr/share/locale/$l/*" ;; esac
done > /tmp/locales
# on a second run they are already gone, so keep the first list
[ -s /tmp/locales ] && cp /tmp/locales $R/etc/dpkg/dpkg.cfg.d/tern-locale
rm -rf $R/usr/share/wallpapers/Next
echo 'path-exclude=/usr/share/wallpapers/Next/*' >> $R/etc/dpkg/dpkg.cfg.d/tern-firmware
find $R/usr/lib/firmware/qcom -mindepth 1 -maxdepth 1 -type d ! -name 'x1e80100' -exec rm -rf {} + 2> /dev/null || true
# the screen-time clock only belongs in the bar of people who have limits
sed -i 's#^Exec=.*#Exec=/usr/libexec/tern-limits-tray#' $R/etc/xdg/autostart/timekpr-client.desktop
printf '#!/bin/sh\nid -nG | grep -qwE "sudo|nopasswdlogin" || exec timekprc\n' > $R/usr/libexec/tern-limits-tray
chmod 755 $R/usr/libexec/tern-limits-tray
# firewall: let the hotspot hand out addresses, and let phones on the home network find this PC
if ! grep -q 'Tern OS' $R/etc/ufw/before.rules; then
  RULES='# Tern OS: hotspot and phone link
-A ufw-before-input -p udp --dport 67 -j ACCEPT
-A ufw-before-input -s 10.42.0.0/16 -p udp --dport 53 -j ACCEPT
-A ufw-before-input -s 10.42.0.0/16 -p tcp --dport 53 -j ACCEPT
-A ufw-before-forward -s 10.42.0.0/16 -j ACCEPT
-A ufw-before-forward -d 10.42.0.0/16 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT'
  for net in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
    for kind in tcp udp; do RULES="$RULES
-A ufw-before-input -s $net -p $kind --dport 1714:1764 -j ACCEPT"; done
  done
  awk -v r="$RULES" '/^# don.t delete the .COMMIT/ { print r; print "" } { print }' $R/etc/ufw/before.rules > $T_RULES
  cat $T_RULES > $R/etc/ufw/before.rules
  rm -f $T_RULES
fi
# AppImages and Electron apps build their own sandbox and need this
printf 'kernel.apparmor_restrict_unprivileged_userns = 0\n' > $R/etc/sysctl.d/60-tern-sandbox.conf
printf '[zram0]\nzram-size = min(ram, 4096)\ncompression-algorithm = zstd\n' > $R/etc/systemd/zram-generator.conf
printf 'vm.swappiness=120\nvm.vfs_cache_pressure=60\n' > $R/etc/sysctl.d/60-tern.conf
printf '[Manager]\nDefaultTimeoutStopSec=15s\n' > $R/etc/systemd/system.conf.d/tern.conf 2> /dev/null || {
  mkdir -p $R/etc/systemd/system.conf.d
  printf '[Manager]\nDefaultTimeoutStopSec=15s\n' > $R/etc/systemd/system.conf.d/tern.conf
}
printf 'network:\n  version: 2\n  renderer: NetworkManager\n' > $R/etc/netplan/01-network-manager-all.yaml 2> /dev/null || true
chmod 600 $R/etc/netplan/*.yaml 2> /dev/null || true
printf '[main]\nplugins=ifupdown,keyfile\ndns=systemd-resolved\n\n[ifupdown]\nmanaged=true\n\n[device]\nwifi.scan-rand-mac-address=no\n' > $R/etc/NetworkManager/NetworkManager.conf
rm -f $R/usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf
for u in plasma-polkit-agent plasma-powerdevil plasma-kwin_x11 plasma-plasmashell plasma-ksmserver plasma-kded plasma-kactivitymanagerd plasma-krunner plasma-xembedsniproxy plasma-gmenudbusmenuproxy; do
  mkdir -p $R/etc/systemd/user/$u.service.d
  printf '[Service]\nTimeoutStartSec=120\n' > $R/etc/systemd/user/$u.service.d/slow-pc.conf
done
rm -rf $R/usr/share/doc-base $R/usr/share/info
find $R/usr/share/doc -type f ! -name copyright -delete
chroot $R systemctl enable tern-online-setup.timer tern-live.service sddm NetworkManager bluetooth cups avahi-daemon power-profiles-daemon systemd-resolved systemd-timesyncd > /dev/null 2>&1 || true
chroot $R systemctl disable openvpn ssh > /dev/null 2>&1 || true
chroot $R sh -c 'printf "LANG=en_US.UTF-8\n" > /etc/default/locale; sed -i "s/^# *en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen; locale-gen >/dev/null 2>&1' || true
