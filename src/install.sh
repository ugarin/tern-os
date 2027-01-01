#!/bin/bash
# Installs the Tern OS layer into a target root. Usage: install.sh <root> <native-build-dir>
set -e
S=$(dirname "$(readlink -f "$0")")
R=$1
N=$2
T=$(mktemp -d)
Q=$R/usr/lib/x86_64-linux-gnu/qt5
SH=$R/usr/share
install -Dm644 $N/terndecoration.so $Q/plugins/org.kde.kdecoration2/terndecoration.so
install -Dm644 $N/ternglass.so $Q/plugins/kwin/effects/plugins/ternglass.so
install -Dm644 $N/ternrounded.so $Q/plugins/kwin/effects/plugins/ternrounded.so
python3 $S/art/icons.py $T/icons > /dev/null
rm -rf $SH/icons/Tern $SH/icons/Tern-dark
cp -a $T/icons/* $SH/icons/
[ -d $S/../cache/wp/TernFlow ] || python3 $S/art/wallpapers.py $S/../cache/wp
cp -r $S/../cache/wp/* $SH/wallpapers/
python3 $S/art/sounds.py $SH/sounds/tern
python3 $S/art/theme.py $T/th
mkdir -p $SH/plasma/desktoptheme
rm -rf $SH/plasma/desktoptheme/tern*
cp -r $T/th/desktoptheme/tern* $SH/plasma/desktoptheme/
cp $T/th/color-schemes/* $SH/color-schemes/
python3 $S/plasma/mkwidgets.py $T/pw
mkdir -p $SH/plasma/plasmoids
rm -rf $SH/plasma/plasmoids/org.tern.*
cp -r $T/pw/* $SH/plasma/plasmoids/
cp -r $S/plasma/launcher $SH/plasma/plasmoids/org.tern.launcher
cp -r $S/plasma/control $SH/plasma/plasmoids/org.tern.control
rm -rf $Q/qml/org/tern/widgets
mkdir -p $Q/qml/org/tern
cp -r $S/plasma/tiles $Q/qml/org/tern/widgets
L=$SH/plasma/look-and-feel
rm -rf $L/org.tern.desktop
cp -r $L/org.kde.breeze.desktop $L/org.tern.desktop
rm -rf $L/org.tern.desktop/{metadata.*,contents/{lockscreen,layouts,splash,previews,defaults}}
cp -r $S/plasma/lnf/* $L/org.tern.desktop/
TK=$SH/plasma/plasmoids/org.kde.plasma.taskmanager/contents/ui/Task.qml
if [ ! -e $TK.dist ]; then chroot $R dpkg-divert --local --rename --divert ${TK#$R}.dist --add ${TK#$R} > /dev/null; fi
cp $TK.dist $TK
python3 $S/plasma/dock-motion.py $TK
mkdir -p $SH/tern/layouts
cp $S/plasma/layouts/* $SH/tern/layouts/
mkdir -p $R/etc/xdg
for f in $S/xdg/*; do case $f in *.head) ;; *) cp $f $R/etc/xdg/ ;; esac; done
python3 $S/art/notify.py $SH/knotifications5 $R/etc/xdg
for m in Light Dark; do grep -vE '^(ColorScheme|Name|shadeSort)' $SH/color-schemes/Tern$m.colors | sed '/^\[General\]$/d;/^\[KDE\]$/,/^$/d' > $T/c$m; done
cat $S/xdg/kdeglobals.head $T/cLight > $R/etc/xdg/kdeglobals
install -Dm644 $S/plasma/Tern.profile $SH/konsole/Tern.profile
install -Dm644 $S/plasma/Tern.colorscheme $SH/konsole/Tern.colorscheme
[ -x $S/install-apps.sh ] && $S/install-apps.sh $R
[ -x $S/install-system.sh ] && $S/install-system.sh $R
rm -rf $T
