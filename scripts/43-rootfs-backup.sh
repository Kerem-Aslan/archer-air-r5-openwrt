#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
grep -vE "^\s*$" etc/init.d/rootfs_backup
grep -rn "nvrammanager -b\|rootfs_backup" etc lib sbin usr/sbin 2>/dev/null | grep -v "^etc/init.d/rootfs_backup" | head
strings -a usr/bin/nvrammanager | grep -iE "backup|bootdone|boot_idx|tp_boot" | head -20
