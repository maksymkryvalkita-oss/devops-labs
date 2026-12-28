#!/bin/bash
# lab1.sh — автоматичне виконання завдань ЛР1 під час provisioning (запускається від root)
set -e

echo "=== Дерево каталогів /home/vagrant/1/2/3"
sudo -u vagrant mkdir -p /home/vagrant/1/2/3
find /home/vagrant/1 -type d

echo "=== /etc/fstab і змонтовані файлові системи"
cat /etc/fstab
findmnt --real

echo "=== Заповнення ФС і обсяг домашнього каталогу"
df -hT
du -sh /home/vagrant

echo "=== LVM на диску /dev/sdb"
apt-get update -qq
apt-get install -y -qq lvm2
# Створюємо PV, VG і LV лише якщо їх ще немає
if ! pvs /dev/sdb >/dev/null 2>&1; then
    pvcreate /dev/sdb
    vgcreate vg_storage /dev/sdb
    lvcreate -n lv_storage -l 100%FREE vg_storage
    mkfs.ext4 -q /dev/vg_storage/lv_storage
fi
mkdir -p /mnt/storage
# Рядок у fstab додаємо один раз
grep -q lv_storage /etc/fstab || echo '/dev/vg_storage/lv_storage /mnt/storage ext4 defaults,nofail 0 2' >> /etc/fstab
systemctl daemon-reload
mount -a
df -hT /mnt/storage
