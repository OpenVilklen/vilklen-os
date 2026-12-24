#!/bin/sh
# Build the live ISO. Runs as root in a privileged debian:trixie container.
set -eux
repo=$(cd "$(dirname "$0")/.." && pwd)
apt-get update
apt-get install -y live-build
work=$(mktemp -d)
cd "$work"
lb config --distribution trixie --architectures amd64 --binary-images iso-hybrid \
    --archive-areas "main contrib non-free-firmware" --debian-installer none \
    --iso-volume "VILKLEN" --bootappend-live "boot=live components quiet hostname=vilklen init=/usr/sbin/vinit"
cp "$repo/iso/packages.list.chroot" config/package-lists/vilklen.list.chroot
mkdir -p config/includes.chroot/opt/vdesk config/hooks/normal
src=$repo/vdesk
cp -r "$src/bin" "$src/session" "$src/apps" "$src/branding" "$src/install.sh" config/includes.chroot/opt/vdesk/
rm -rf config/includes.chroot/opt/vdesk/apps/target
cp "$repo/iso/vilklen.hook.chroot" config/hooks/normal/9000-vilklen.hook.chroot
chmod +x config/hooks/normal/9000-vilklen.hook.chroot
mkdir -p config/includes.chroot/opt/vilklen/login
cp -r "$repo/iso/files" "$repo/comps/bin" config/includes.chroot/opt/vilklen/
cp "$repo/comps/vilklen-login/dist/pam.d/vilklen-login" config/includes.chroot/opt/vilklen/login/pam
cp "$repo/comps/vilklen-login/dist/systemd/vilklen-login@.service" config/includes.chroot/opt/vilklen/login/unit
# Our own boot menu instead of the Debian one (BIOS: isolinux, UEFI: grub).
mkdir -p config/bootloaders
for d in isolinux syslinux_common grub-pc; do
    cp -a "/usr/share/live/build/bootloaders/$d" config/bootloaders/
done
for d in . isolinux syslinux_common grub-pc; do
    rm -f "config/bootloaders/$d/splash.png"
    cp "$repo/iso/splash.svg" "config/bootloaders/$d/splash.svg"
done
sed -i 's/^menu title .*/menu title Vilklen OS/' config/bootloaders/syslinux_common/menu.cfg
sed -i 's/^title-text: .*/title-text: ""/' config/bootloaders/grub-pc/live-theme/theme.txt
cp "$repo/iso/menu.hook.binary" config/hooks/normal/9000-menu.hook.binary
chmod +x config/hooks/normal/9000-menu.hook.binary
lb build
mv ./*.iso "$repo/vilklen-os.iso"
