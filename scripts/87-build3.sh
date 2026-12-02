#!/bin/bash
set -e
cd ~/openwrt
git add -A files target/linux/generic/pending-6.18 2>/dev/null || true
git -c user.name=r5-port -c user.email=r5-port@localhost commit -q -m "r5 test build3: rtl8365mb cold-boot fixes, wifi auto-on overlay, diag page" || true
git format-patch -1 -o /mnt/d/archer-r5-openwrt/port/ >/dev/null
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 > ~/r5work/build3.log 2>&1 && echo BUILD3_OK || { echo BUILD3_FAIL; make -j1 V=s target/linux/compile > ~/r5work/build3-v.log 2>&1; tail -40 ~/r5work/build3-v.log; exit 1; }
O=bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build3-wifi-diag && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build3-wifi-diag/
ls -la --time-style=+%H:%M $O | grep air-r5
