#!/bin/bash
correct_kernel="6.8.0-40"
xubuntu_iso="xubuntu-22.04.5-desktop-amd64.iso"

sudo apt-get install zram-tools binwalk casper genisoimage live-boot live-boot-initramfs-tools squashfs-tools xorriso linux-image-${correct_kernel}-generic -y

# przygotowanie 
wget https://cdimage.ubuntu.com/xubuntu/releases/22.04.5/release/xubuntu-22.04.5-desktop-amd64.iso
sudo mkdir isomount
sudo mount -o loop $xubuntu_iso isomount
sudo mkdir extracted
sudo rsync --exclude=/casper/filesystem.squashfs -a isomount/ extracted
sudo unsquashfs isomount/casper/filesystem.squashfs
sudo mv squashfs-root edit

# chroot
sudo mount -o bind /run/ edit/run
sudo cp /etc/hosts edit/etc/
sudo mount --bind /dev/ edit/dev
sudo chroot edit

mount -t proc none /proc
mount -t sysfs none /sys
mount -t devpts none /dev/pts

echo "deb http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse" > /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-backports main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.canonical.com/ubuntu/ jammy partner" >> /etc/apt/sources.list

# purge
sudo snap disable core20
sudo snap disable lxd
sudo snap disable snapd
cd /var/snap
sudo umount *
cd /
sudo snap remove core20
sudo snap remove lxd
sudo snap remove snapd
sudo snap remove core20
sudo snap remove snapd
apt -y --auto-remove purge thunderbird libreoffice* cups* gimp* modemmanager snapd remmina ppp transmission-common \
    language-pack-de language-pack-es language-pack-fr  language-pack-pt  language-pack-zh*

# purge 2a
apt -y --auto-remove purge gnome-disk-utility gnome-accessibility-themes gnome-font-viewer gnome-sudoku gparted gnome-themes-extra language-pack-bn language-pack-hi language-pack-ja language-pack-xh laptop-detect manpages memtest86+ p7zip-full pulseaudio rhythmbox synaptic xfce4-task* pipewire xfburn bluez btrfs-progs language-pack-it language-pack-ru zfs-initramfs* zfs-zed* zfsutils-linux* yelp* yelp-xsl* \
       xubuntu-community-wallpapers-jammy xfsprogs unattended-upgrades speech* \
       apparmor cryptsetup* xfce4-screenshooter xfce4-screensaver xfce4-notes xfce4-clipman xfce4-*-plugin xfce4-dict bluez* gnome-mines gnome-menus gnome-system-tools* hexchat \
       mate-calc pastebinit xubuntu-docs doc-base lightdm gdm3 xubuntu-desktop xfce4* modemmanager xubuntu-wallpapers thunar plymouth printer-driver* tumbler language-pack-gnome-en alsa-base adwaita-icon-theme-full \
       fonts* adwaita-icon-theme dmz-cursor-theme ftp ubiquity*

# purge 2b
apt -y --auto-remove purge gnome-disk-utility gnome-accessibility-themes gnome-font-viewer gnome-sudoku gparted gnome-themes-extra language-pack-bn language-pack-hi language-pack-ja language-pack-xh laptop-detect manpages memtest86+ p7zip-full pulseaudio rhythmbox synaptic xfce4-task* pipewire xfburn bluez btrfs-progs zfs-initramfs* zfs-zed* zfsutils-linux* yelp* yelp-xsl* \
       xubuntu-community-wallpapers-jammy xfsprogs unattended-upgrades speech* \
       apparmor cryptsetup* xfce4-screenshooter xfce4-screensaver xfce4-notes xfce4-clipman xfce4-*-plugin xfce4-dict bluez* gnome-mines gnome-menus gnome-system-tools* hexchat \
       mate-calc pastebinit xubuntu-docs doc-base lightdm xubuntu-desktop xfce4* modemmanager xubuntu-wallpapers thunar plymouth printer-driver* tumbler language-pack-gnome-en alsa-base adwaita-icon-theme-full \
       fonts* adwaita-icon-theme dmz-cursor-theme ftp ubiquity*

# no gui
sudo systemctl set-default multi-user.target

# update i ręczne usunięcie nowego kernela
apt update
apt upgrade -y
read -p "Enter kernel version ie. 6.8.0-50: " new_kernel
apt purge linux-hwe-*-headers-${new_kernel} linux-hwe-*-headers-${new_kernel} linux-headers-${new_kernel}-generic \
    linux-image-${new_kernel}-generic linux-modules-${new_kernel}-generic linux-modules-extra-${new_kernel}-generic \
    linux-tools-${new_kernel}-generic -y

# software
apt install zram-tools btop tmux software-properties-common -y
add-apt-repository ppa:deadsnakes/ppa
apt install curl python3.12 git python3.12-venv -y
curl -sS https://bootstrap.pypa.io/get-pip.py | python3.12
sudo pip install venv

## cuda toolkit
wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-ubuntu2204.pin
sudo mv cuda-ubuntu2204.pin /etc/apt/preferences.d/cuda-repository-pin-600
wget https://developer.download.nvidia.com/compute/cuda/12.9.0/local_installers/cuda-repo-ubuntu2204-12-9-local_12.9.0-575.51.03-1_amd64.deb
sudo dpkg -i cuda-repo-ubuntu2204-12-9-local_12.9.0-575.51.03-1_amd64.deb
sudo cp /var/cuda-repo-ubuntu2204-12-9-local/cuda-*-keyring.gpg /usr/share/keyrings/
sudo apt-get update
sudo apt-get -y install cuda-toolkit-12-9
## cudnn
wget https://developer.download.nvidia.com/compute/cudnn/9.9.0/local_installers/cudnn-local-repo-ubuntu2204-9.9.0_1.0-1_amd64.deb
sudo dpkg -i cudnn-local-repo-ubuntu2204-9.9.0_1.0-1_amd64.deb
sudo cp /var/cudnn-local-repo-ubuntu2204-9.9.0/cudnn-*-keyring.gpg /usr/share/keyrings/
sudo apt-get update
sudo apt-get -y install cudnn cuda-drivers

rm -r var/cud* *.deb

# exo
mkdir -p /root/.cache

# na wszelki
apt install --reinstall linux-hwe-6.8-headers-6.8.0-40 linux-hwe-6.8-headers-6.8.0-40 linux-headers-6.8.0-40-generic linux-image-6.8.0-40-generic linux-modules-6.8.0-40-generic linux-modules-extra-6.8.0-40-generic linux-tools-6.8.0-40-generic -y

# purge manuals
find /usr/share/doc -depth -type f ! -name copyright|xargs rm || true
find /usr/share/doc -empty|xargs rmdir || true
rm -rf /usr/share/groff/* /usr/share/info/*
rm -rf /usr/share/lintian/* /usr/share/linda/* /var/cache/man/*
rm -rf /usr/share/man/*

# cleanup
apt-get autopurge -y
apt clean
apt-get clean
rm -rf /tmp/* ~/.bash_history
rm /var/lib/dbus/machine-id
rm /sbin/initctl
dpkg-divert --rename --remove /sbin/initctl

# exit chroot
umount /proc
umount /sys
umount /dev/pts
exit

sudo umount edit/run
sudo umount edit/dev

# boot tweaks
sudo sed -i 's/set timeout=30/set timeout=1/' extracted/boot/grub/grub.cfg
sudo sed -i 's|linux   /casper/vmlinuz file=/cdrom/preseed/xubuntu.seed maybe-ubiquity quiet splash ---|linux   /casper/vmlinuz file=/cdrom/preseed/xubuntu.seed maybe-ubiquity toram ---|' extracted/boot/grub/grub.cfg

# fs
sudo mount -o loop ${xubuntu_iso} isomount
sudo rm -r initrdconf/ initrdmount/
sudo rm extracted/casper/vmlinuz
sudo cp edit/boot/vmlinuz extracted/casper/vmlinuz
sudo chmod 644 extracted/casper/vmlinuz
sudo cp -L edit/boot/vmlinuz extracted/casper/vmlinuz

# kernel
sudo mkdir initrdmount
sudo unmkinitramfs -v extracted/casper/initrd initrdmount
sudo cp -R initrdmount/main/conf conf
sudo mv conf initrdconf
sudo cp -R initrdmount/main/scripts initrdconf/scripts
sudo mkinitramfs -d initrdconf -o ninitrd
sudo rm extracted/casper/initrd
sudo mv ninitrd extracted/casper/initrd
sudo rm edit/boot/initrd.img-*
sudo rm edit/boot/vmlinuz-*

# iso
sudo chmod +w extracted/casper/filesystem.manifest
sudo su
sudo chroot edit dpkg-query -W --showformat='${Package} ${Version}\n' > extracted/casper/filesystem.manifest
sudo cp extracted/casper/filesystem.manifest extracted/casper/filesystem.manifest-desktop
sudo sed -i '/ubiquity/d' extracted/casper/filesystem.manifest-desktop
sudo sed -i '/casper/d' extracted/casper/filesystem.manifest-desktop
sudo rm extracted/casper/filesystem.squashfs
sudo rm extracted/casper/filesystem.squashfs.gpg
sudo mksquashfs edit extracted/casper/filesystem.squashfs -comp xz
sudo printf $(du -sx --block-size=1 edit | cut -f1) > extracted/casper/filesystem.size
# sudo nano extracted/README.diskdefines
version="0.9.11"
echo "#define DISKNAME  EXObuntu ${version} Ubuntu Remix amd64" > extracted/README.diskdefines
echo "#define TYPE  binary" >> extracted/README.diskdefines
echo "#define TYPEbinary  1" >> extracted/README.diskdefines
echo "#define ARCH  amd64" >> extracted/README.diskdefines
echo "#define ARCHamd64  1" >> extracted/README.diskdefines
echo "#define ARCHi386  0" >> extracted/README.diskdefines
echo "#define DISKNUM  1" >> extracted/README.diskdefines
echo "#define DISKNUM1  1" >> extracted/README.diskdefines
echo "#define TOTALNUM  0" >> extracted/README.diskdefines
echo "#define TOTALNUM0  1" >> extracted/README.diskdefines
cd extracted
sudo rm md5sum.txt
sudo find -type f -print0 | xargs -0 md5sum | grep -v isolinux/boot.cat | tee md5sum.txt
cd ..
#sudo dd bs=1 count=446 if=${xubuntu_iso} of=mbr.img
#sudo dd bs=512 count=10072 skip=6304720 if=${xubuntu_iso} of=EFI.img
sudo xorriso -outdev EXObuntu-${version}-LiveCD.iso -map extracted / -- -volid "EXObuntu ${version}" -boot_image grub grub2_mbr=mbr.img -boot_image any partition_table=on -boot_image any partition_cyl_align=off -boot_image any partition_offset=16 -boot_image any mbr_force_bootable=on -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b EFI.img -boot_image any appended_part_as=gpt -boot_image any iso_mbr_part_type=a2a0d0ebe5b9334487c068b6b72699c7 -boot_image any cat_path='/boot.catalog' -boot_image grub bin_path='/boot/grub/i386-pc/eltorito.img' -boot_image any platform_id=0x00 -boot_image any emul_type=no_emulation -boot_image any load_size=2048 -boot_image any boot_info_table=on -boot_image grub grub2_boot_info=on -boot_image any next -boot_image any efi_path=--interval:appended_partition_2:all:: -boot_image any platform_id=0xef -boot_image any emul_type=no_emulation -boot_image any load_size=4349952
