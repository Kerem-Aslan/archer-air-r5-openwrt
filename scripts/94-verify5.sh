#!/bin/bash
O=~/openwrt/bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
cd ~/r5work && rm -rf v5 && mkdir v5 && cd v5 && tar -xf $O/$P-squashfs-sysupgrade.bin && unsquashfs -q -d rfs $(find . -name root) >/dev/null 2>&1
K=$(find . -name kernel); dumpimage -T flat_dt -p 1 -o d.dtb $K >/dev/null 2>&1
echo "wifi=$(fdtget d.dtb /soc@0/wifi@c000000 status) envtools=$(grep -c archer-air-r5 rfs/etc/uci-defaults/30_uboot-envtools) overlay=$(grep -c "proto='dhcp'" rfs/etc/uci-defaults/90-r5-all-ports-lan) r5diag=$(ls rfs/etc/init.d/r5diag | wc -l)"
M=$(find rfs/lib/modules -name ath11k.ko); ls -la --time-style=+%H:%M $M | cut -c25-
