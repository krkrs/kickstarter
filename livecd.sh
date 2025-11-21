#!/bin/bash

correct_kernel="6.8.0-87"
ubuntu_iso="ubuntu-22.04.5-desktop-amd64.iso"

sudo apt-get install zram-tools binwalk casper genisoimage live-boot live-boot-initramfs-tools squashfs-tools xorriso linux-image-${correct_kernel}-generic -y

# przygotowanie 
wget https://releases.ubuntu.com/jammy/ubuntu-22.04.5-desktop-amd64.iso
mkdir isomount extracted -p
mount -o loop $ubuntu_iso isomount
rsync --exclude=/casper/filesystem.squashfs -a isomount/ extracted
unsquashfs isomount/casper/filesystem.squashfs
mv squashfs-root edit

# chroot
mount -o bind /run/ edit/run
cp /etc/hosts edit/etc/
mount --bind /dev/ edit/dev
chroot edit

mount -t proc none /proc
mount -t sysfs none /sys
mount -t devpts none /dev/pts

echo "deb http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse" > /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.ubuntu.com/ubuntu/ jammy-backports main restricted universe multiverse" >> /etc/apt/sources.list
echo "deb http://archive.canonical.com/ubuntu/ jammy partner" >> /etc/apt/sources.list

# purge
#sudo snap disable core20
#sudo snap disable lxd
#sudo snap disable snapd
#cd /var/snap
#sudo umount *
#cd /
#sudo snap remove core20
#sudo snap remove lxd
#sudo snap remove snapd
#sudo snap remove core20
#sudo snap remove snapd
apt -y --auto-remove purge thunderbird libreoffice* cups* gimp* modemmanager remmina ppp transmission-common \
    language-pack-de language-pack-es language-pack-fr  language-pack-pt  language-pack-zh*

# purge 2
apt -y --auto-remove purge gnome-disk-utility gnome-accessibility-themes gnome-font-viewer gnome-sudoku gparted gnome-themes-extra laptop-detect manpages \
        memtest86+ p7zip-full rhythmbox synaptic bluez btrfs-progs zfs-initramfs* zfs-zed* zfsutils-linux* xfsprogs unattended-upgrades speech* apparmor \
        cryptsetup* bluez* gnome-mines modemmanager plymouth tumbler ftp ubiquity*

# no gui
#systemctl set-default multi-user.target

# update i ręczne usunięcie nowego kernela
#apt update
#apt upgrade -y
#apt -y --auto-remove purge linux-image-6.8.0-40-generic

# software
apt install zram-tools btop tmux software-properties-common nvidia-driver-580 -y

# skip setup
addUser student
usermod -a G sudo student
apt -y --auto-remove purge gnome-initial-setup 

# ros2
locale-gen en_US en_US.UTF-8
update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8
apt install software-properties-common
add-apt-repository universe
apt update && apt install curl -y
export ROS_APT_SOURCE_VERSION=$(curl -s https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest | grep -F "tag_name" | awk -F\" '{print $4}')
curl -L -o /tmp/ros2-apt-source.deb "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/ros2-apt-source_${ROS_APT_SOURCE_VERSION}.$(. /etc/os-release && echo ${UBUNTU_CODENAME:-${VERSION_CODENAME}})_all.deb"
dpkg -i /tmp/ros2-apt-source.deb
apt update
apt upgrade -y
apt install ros-humble-desktop ros-dev-tools


# vscode
wget https://go.microsoft.com/fwlink/?LinkID=760868
mv index* code.deb
dpkg -i code.deb
rm code.deb

# unitree_sdk2
apt-get update
apt-get install -y cmake g++ build-essential libyaml-cpp-dev libeigen3-dev libboost-all-dev libspdlog-dev libfmt-dev
git clone https://github.com/unitreerobotics/unitree_ros2
apt -y  install ros-humble-rmw-cyclonedds-cpp
apt -y  install ros-humble-rosidl-generator-dds-idl
apt -y  install libyaml-cpp-dev
source /opt/ros/humble/setup.bash
cd unitree_ros2
colcon build
cd ..
mv unitree_ros2 home/student
chown -R student:student home/student

# kernel
apt install --reinstall linux-hwe-6.8-headers-6.8.0-87 linux-hwe-6.8-headers-6.8.0-87 linux-headers-6.8.0-87-generic \
        linux-image-6.8.0-87-generic linux-modules-6.8.0-87-generic linux-modules-extra-6.8.0-87-generic linux-tools-6.8.0-87-generic -y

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

umount edit/run
umount edit/dev

# boot tweaks
sed -i 's/set timeout=30/set timeout=1/' extracted/boot/grub/grub.cfg
sed -i 's|linux   /casper/vmlinuz file=/cdrom/preseed/xubuntu.seed maybe-ubiquity quiet splash ---|linux   /casper/vmlinuz file=/cdrom/preseed/xubuntu.seed maybe-ubiquity toram ---|' extracted/boot/grub/grub.cfg
sed 's/maybe-ubiquity quiet splash/toram/g' extracted/boot/grub/grub.cfg > extracted/boot/grub/grub.cfg

# fs
mount -o loop ${ubuntu_iso} isomount
rm -r initrdconf/ initrdmount/
rm extracted/casper/vmlinuz
cp edit/boot/vmlinuz extracted/casper/vmlinuz
chmod 644 extracted/casper/vmlinuz
cp -L edit/boot/vmlinuz extracted/casper/vmlinuz

# kernel
mkdir initrdmount
unmkinitramfs -v extracted/casper/initrd initrdmount
cp -R initrdmount/main/conf conf
mv conf initrdconf
cp -R initrdmount/main/scripts initrdconf/scripts
mkinitramfs -d initrdconf -o ninitrd
rm extracted/casper/initrd
mv ninitrd extracted/casper/initrd
rm edit/boot/initrd.img-*
rm edit/boot/vmlinuz-*

# iso
chmod +w extracted/casper/filesystem.manifest
chroot edit dpkg-query -W --showformat='${Package} ${Version}\n' > extracted/casper/filesystem.manifest
cp extracted/casper/filesystem.manifest extracted/casper/filesystem.manifest-desktop
sed -i '/ubiquity/d' extracted/casper/filesystem.manifest-desktop
sed -i '/casper/d' extracted/casper/filesystem.manifest-desktop
rm extracted/casper/filesystem.squashfs
rm extracted/casper/filesystem.squashfs.gpg
mksquashfs edit extracted/casper/filesystem.squashfs -comp xz
printf $(du -sx --block-size=1 edit | cut -f1) > extracted/casper/filesystem.size
# sudo nano extracted/README.diskdefines
version="0.9.11"
echo "#define DISKNAME  ROS2Fast ${version} Ubuntu Remix amd64" > extracted/README.diskdefines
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
rm md5sum.txt
find -type f -print0 | xargs -0 md5sum | grep -v isolinux/boot.cat | tee md5sum.txt
cd ..
#dd bs=1 count=446 if=${ubuntu_iso} of=mbr.img
#dd bs=512 count=10072 skip=6304720 if=${ubuntu_iso} of=EFI.img
xorriso -outdev ROS2Fast-${version}-LiveCD.iso -map extracted / -- -volid "ROS2Fast ${version}" -boot_image grub grub2_mbr=mbr.img -boot_image any partition_table=on -boot_image any partition_cyl_align=off -boot_image any partition_offset=16 -boot_image any mbr_force_bootable=on -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b EFI.img -boot_image any appended_part_as=gpt -boot_image any iso_mbr_part_type=a2a0d0ebe5b9334487c068b6b72699c7 -boot_image any cat_path='/boot.catalog' -boot_image grub bin_path='/boot/grub/i386-pc/eltorito.img' -boot_image any platform_id=0x00 -boot_image any emul_type=no_emulation -boot_image any load_size=2048 -boot_image any boot_info_table=on -boot_image grub grub2_boot_info=on -boot_image any next -boot_image any efi_path=--interval:appended_partition_2:all:: -boot_image any platform_id=0xef -boot_image any emul_type=no_emulation -boot_image any load_size=4349952
