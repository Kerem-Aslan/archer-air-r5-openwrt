#!/bin/bash
O=~/openwrt/bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build4 && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build4/
cd ~/r5work && rm -rf v4 && mkdir v4 && cd v4 && tar -xf $O/$P-squashfs-sysupgrade.bin && unsquashfs -q -d rfs $(find . -name root) >/dev/null 2>&1
echo "envtools in rootfs: $(grep -l 'archer-air-r5' rfs/etc/uci-defaults/* 2>/dev/null | tr '\n' ' ')"
grep -A2 "archer-air-r5" rfs/etc/uci-defaults/30_uboot-envtools 2>/dev/null | head -3
echo "AP overlay: $(grep -c "proto='dhcp'\|dhcp.lan.ignore\|lan_fallback.ipaddr" rfs/etc/uci-defaults/90-r5-all-ports-lan) markers; r5diag: $(ls rfs/etc/init.d/r5diag 2>&1)"
K=$(find . -name kernel); dumpimage -T flat_dt -p 1 -o d.dtb $K >/dev/null 2>&1; echo "wifi=$(fdtget d.dtb /soc@0/wifi@c000000 status)"
sha256sum $O/$P-squashfs-sysupgrade.bin
