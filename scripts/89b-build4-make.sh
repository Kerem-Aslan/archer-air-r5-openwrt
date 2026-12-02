#!/bin/bash
set -e
cd ~/openwrt
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 >> ~/r5work/build4.log 2>&1 && echo BUILD4_OK || { echo BUILD4_FAIL; tail -30 ~/r5work/build4.log; exit 1; }
O=bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build4 && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build4/
cd ~/r5work && rm -rf v4 && mkdir v4 && cd v4 && tar -xf ~/openwrt/$O/$P-squashfs-sysupgrade.bin && unsquashfs -q -d rfs $(find . -name root) >/dev/null 2>&1
grep -l "archer-air-r5" rfs/etc/uci-defaults/* ; grep -c "proto='dhcp'" rfs/etc/uci-defaults/90-r5-all-ports-lan; ls rfs/etc/init.d/r5diag
sha256sum ~/openwrt/$O/$P-squashfs-sysupgrade.bin
