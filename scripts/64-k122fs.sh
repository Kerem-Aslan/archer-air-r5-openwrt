#!/bin/bash
K=~/r5work/extracted/v1.2.2/Image
for s in "squashfs" "SQUASHFS error" "UBIFS" "rootfstype" "mtd:ubi_rootfs" "ubi_rootfs" "ubiblock" "root=" "UBIFS-XZ\|xz" "dm-verity\|verity" "ktrk"; do printf "%-22s %s\n" "$s" "$(strings -a $K | grep -c -- "$s")"; done
strings -a $K | grep -iE "^(ubifs|squashfs).*(compr|xz)|compressor|unknown compression|rootfstype|ubi.mtd|mtd:" | sort -u | head -20
tail -c 3000 ~/r5work/notes 2>/dev/null; tail -2 /mnt/d/archer-r5-openwrt/notes/openwrt-prep.log
