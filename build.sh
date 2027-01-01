#!/bin/bash
# Builds Tern OS from scratch on Ubuntu 24.04. Usage: sudo ./build.sh [version]
set -e
[ "$(id -u)" = 0 ] || {
  echo "Run this with sudo."; exit 1
}
cd "$(dirname "$(readlink -f "$0")")"
export VERSION=${1:-1.1}
W=$PWD/work
R=$W/rootfs
mkdir -p $W release
apt-get update
apt-get install -y debootstrap squashfs-tools xorriso mtools dosfstools grub-pc-bin grub-efi-amd64-bin grub-efi-amd64-signed shim-signed grub-common librsvg2-bin imagemagick ffmpeg python3-numpy python3-pil \
  kwin-dev libkdecorations2-dev extra-cmake-modules cmake g++ libkf5coreaddons-dev libkf5config-dev libkf5windowsystem-dev libqt5x11extras5-dev libepoxy-dev
cmake -S src/native -B $W/native -DCMAKE_INSTALL_PREFIX=/usr -DKDE_INSTALL_USE_QT_SYS_PATHS=ON
make -C $W/native -j"$(nproc)"
[ -e $R/etc/debian_version ] || debootstrap --variant=minbase --components=main,restricted,universe,multiverse noble $R http://archive.ubuntu.com/ubuntu
cat > $R/etc/apt/sources.list << X
deb http://archive.ubuntu.com/ubuntu noble main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-updates main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu noble-security main restricted universe multiverse
X
printf '#!/bin/sh\nexit 101\n' > $R/usr/sbin/policy-rc.d
chmod +x $R/usr/sbin/policy-rc.d
printf 'Package: snapd\nPin: release *\nPin-Priority: -1\n' > $R/etc/apt/preferences.d/no-snap
cp -L /etc/resolv.conf $R/etc/resolv.conf
in_root() { chroot $R /usr/bin/env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive "$@"; }
for m in proc sys dev dev/pts; do mountpoint -q $R/$m || mount --bind /$m $R/$m; done
trap 'for m in dev/pts dev sys proc; do umount -l $R/$m 2> /dev/null || true; done' EXIT
in_root dpkg --add-architecture i386
in_root apt-get update
in_root apt-get install -y --no-install-recommends $(tr '\n' ' ' < src/packages.txt)
in_root apt-get install -y --no-install-recommends wine wine64 wine32:i386 winetricks libgl1-mesa-dri:i386 mesa-vulkan-drivers:i386 libasound2-plugins:i386 libpulse0:i386 libgnutls30t64:i386 libvulkan1:i386 libfreetype6:i386 fonts-wine wine-binfmt gamemode
# the browser comes straight from its maker, always the current release
install -d $R/etc/apt/keyrings
curl -fsSL -o $R/etc/apt/keyrings/packages.mozilla.org.asc https://packages.mozilla.org/apt/repo-signing-key.gpg
[ "$(gpg --show-keys --with-colons $R/etc/apt/keyrings/packages.mozilla.org.asc | awk -F: '/^fpr/{print $10; exit}')" = 35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3 ]
printf 'Types: deb\nURIs: https://packages.mozilla.org/apt\nSuites: mozilla\nComponents: main\nSigned-By: /etc/apt/keyrings/packages.mozilla.org.asc\n' > $R/etc/apt/sources.list.d/mozilla.sources
printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' > $R/etc/apt/preferences.d/mozilla
echo 'deb http://security.ubuntu.com/ubuntu jammy-security main' > $R/etc/apt/sources.list.d/jammy-mail.list
printf 'Package: *\nPin: release n=jammy\nPin-Priority: -10\n\nPackage: thunderbird*\nPin: release n=jammy\nPin-Priority: 1001\n' > $R/etc/apt/preferences.d/jammy-mail
in_root apt-get update
in_root apt-get install -y --no-install-recommends --allow-downgrades firefox thunderbird
rm -f $R/etc/apt/sources.list.d/jammy-mail.list $R/etc/apt/preferences.d/jammy-mail
src/install.sh $R $W/native
src/build-iso.sh $R release/tern-os-$VERSION-amd64.iso
ls -l release; [ "$(stat -c %s release/tern-os-$VERSION-amd64.iso)" -lt 2147483648 ] || echo "WARNING: too big for a GitHub release (2 GB limit)"
