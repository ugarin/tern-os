#!/bin/bash
# Turns a prepared root into a hybrid ISO (BIOS + UEFI + Secure Boot). build-iso.sh <root> <out.iso>
set -e
R=$(readlink -f $1)
O=$(readlink -m $2)
V=${VERSION:-1.0}
W=$(dirname $O)/iso-work
rm -rf $W
mkdir -p $W/{casper,.disk,boot/grub,EFI/boot}
for m in run dev/pts dev sys proc; do umount -l $R/$m 2> /dev/null || true; done
mount --bind /proc $R/proc
mount --bind /sys $R/sys
mount --bind /dev $R/dev
[ -n "$MINI" ] || chroot $R update-initramfs -u -k all > /dev/null
umount -l $R/dev $R/sys $R/proc
# leave no trace of the build machine
if [ -z "$MINI" ]; then
  rm -rf $R/tmp/* $R/tmp/.[!.]* $R/var/tmp/* $R/var/cache/apt/*.bin $R/var/cache/apt/archives/*.deb $R/var/lib/apt/lists/* $R/root/.[!.]* $R/usr/sbin/policy-rc.d $R/etc/apt/preferences.d/no-snap.bak $R/var/lib/dbus/machine-id $R/etc/ssh/ssh_host_* $R/etc/resolv.conf
  find $R/var/log -type f -delete
  : > $R/etc/machine-id
  ln -s ../run/systemd/resolve/stub-resolv.conf $R/etc/resolv.conf
fi
K=$(ls $R/boot/vmlinuz-* | sort -V | tail -1)
cp $K $W/casper/vmlinuz
cp $R/boot/initrd.img-${K##*vmlinuz-} $W/casper/initrd
[ -f $R/boot/memtest86+x64.bin ] && cp $R/boot/memtest86+x64.bin $W/casper/memtest
chroot $R dpkg-query -W --showformat='${Package} ${Version}\n' > $W/casper/filesystem.manifest
du -sx --block-size=1 $R | cut -f1 > $W/casper/filesystem.size
[ -n "$MINI" ] && touch $W/casper/filesystem.squashfs || mksquashfs $R $W/casper/filesystem.squashfs -noappend ${SQ:--comp xz -Xbcj x86 -b 1M} -wildcards -e 'boot/initrd.img-*' 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' > $W/../squash.log
echo "Tern OS $V \"Tern\" - Release amd64" > $W/.disk/info
G=$R/usr/share/grub/themes/tern
mkdir -p $W/boot/grub/themes $W/boot/grub/{x86_64-efi,i386-pc}
cp -r $G $W/boot/grub/themes/
cp $G/unicode.pf2 $W/boot/grub/
cat > $W/boot/grub/grub.cfg << 'X'
set default=0
set timeout=6
loadfont /boot/grub/unicode.pf2
loadfont /boot/grub/themes/tern/plex20.pf2
loadfont /boot/grub/themes/tern/plex16.pf2
insmod all_video
insmod gfxterm
insmod png
insmod gfxmenu
set gfxmode=1280x800,1024x768,auto
terminal_output gfxterm
set theme=/boot/grub/themes/tern/theme.txt
set gfxpayload=keep
menuentry "Try or install Tern OS" { linux /casper/vmlinuz boot=casper quiet splash --- ; initrd /casper/initrd }
menuentry "Safe graphics" { linux /casper/vmlinuz boot=casper nomodeset quiet splash --- ; initrd /casper/initrd }
if [ "$grub_platform" = pc ]; then
  menuentry "Test the memory" { linux /casper/memtest }
fi
menuentry "Check this disc or USB stick for errors" { linux /casper/vmlinuz boot=casper integrity-check quiet splash --- ; initrd /casper/initrd }
X
cp /usr/lib/shim/shimx64.efi.signed.latest $W/EFI/boot/bootx64.efi 2> /dev/null || cp /usr/lib/shim/shimx64.efi.signed $W/EFI/boot/bootx64.efi
cp /usr/lib/shim/mmx64.efi $W/EFI/boot/
cp /usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed $W/EFI/boot/grubx64.efi
cp -r /usr/lib/grub/x86_64-efi/*.{mod,lst} $W/boot/grub/x86_64-efi/
cp -r /usr/lib/grub/i386-pc/*.{mod,lst} $W/boot/grub/i386-pc/
truncate -s 10M $W/../efi.img
mkfs.vfat -n TERNEFI $W/../efi.img > /dev/null
mmd -i $W/../efi.img ::/EFI ::/EFI/boot
mcopy -i $W/../efi.img $W/EFI/boot/*.efi ::/EFI/boot/
printf 'search --file --set=root /casper/vmlinuz\nset prefix=($root)/boot/grub\n' > $W/../early.cfg
grub-mkimage -O i386-pc -o $W/../core.img -p /boot/grub -c $W/../early.cfg biosdisk iso9660 part_msdos part_gpt search search_fs_file normal linux configfile gfxterm png all_video font echo test
mkdir -p $W/boot/grub/bios
cat /usr/lib/grub/i386-pc/cdboot.img $W/../core.img > $W/boot/grub/bios/eltorito.img
(cd $W && find . -type f ! -name md5sum.txt ! -path './boot/grub/bios/*' -print0 | sort -z | xargs -0 md5sum > md5sum.txt)
xorriso -as mkisofs -r -V 'TERN_OS' -o $O -J -joliet-long -iso-level 3 --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img -partition_offset 16 --mbr-force-bootable -append_partition 2 0xef $W/../efi.img -appended_part_as_gpt -c boot.catalog -b boot/grub/bios/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info -eltorito-alt-boot -e '--interval:appended_partition_2:all::' -no-emul-boot $W 2>&1 | tail -2
rm -rf $W
sha256sum $O | sed "s# .*/# #" > $O.sha256
ls -lh $O
