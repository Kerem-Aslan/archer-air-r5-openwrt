#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
O=~/openwrt/bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
V=~/r5work/verify3; rm -rf $V; mkdir -p $V; cd $V
tar -tf $O/$P-squashfs-sysupgrade.bin; tar -xf $O/$P-squashfs-sysupgrade.bin
K=$(find . -name kernel | head -1); R=$(find . -name root | head -1)
dumpimage -T flat_dt -p 1 -o r5.dtb $K >/dev/null 2>&1; echo "wifi=$(fdtget r5.dtb /soc@0/wifi@c000000 status) q6=$(fdtget r5.dtb /soc@0/remoteproc@cd00000 status)"
unsquashfs -q -d rfs $R >/dev/null 2>&1
grep -h "ipaddr\|r5diag enable" rfs/etc/uci-defaults/90-r5-all-ports-lan; ls -la rfs/etc/init.d/r5diag rfs/usr/sbin/r5-diag | cut -c1-60
grep -c "R5-OpenWrt-Test" rfs/usr/sbin/r5-diag
grep -l "790-r5" ~/openwrt/build_dir/target-*/linux-qualcommax_ipq50xx/linux-*/patches/series 2>/dev/null || ls ~/openwrt/build_dir/target-*/linux-qualcommax_ipq50xx/linux-6.18*/patches/generic-pending 2>/dev/null | grep -c 790-r5 || true
grep -rl "msleep(98)\|98 ms\|SERDES_PLL_SETTLE\|settle" ~/openwrt/build_dir/target-*/linux-qualcommax_ipq50xx/linux-6.18*/drivers/net/dsa/realtek/rtl8365mb*.c 2>/dev/null | head -2
sha256sum $O/$P-squashfs-sysupgrade.bin
