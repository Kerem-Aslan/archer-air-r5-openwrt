#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
O=~/openwrt/bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
V=~/r5work/verify; rm -rf $V; mkdir -p $V; cd $V
echo "### 1. container (nvrammanager rules)"
python3 -I /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $O/$P-squashfs-factory.bin --extract-ubi fw.ubi
cmp <(tail -c +1 fw.ubi) $O/$P-squashfs-factory.ubi && echo "UBI in factory.bin == factory.ubi"
echo "### 2. UBI volumes"
ubireader_display_info fw.ubi | grep -E "Volume Name|vol_type|LEB Size|Min I/O|PEB Size" | tr -s ' \t' ' ' | sort | uniq -c
ubireader_extract_images -o vols fw.ubi >/dev/null; ls -la vols/*/
K=$(ls vols/*/*kernel*); R=$(ls vols/*/*rootfs.ubifs 2>/dev/null || ls vols/*/*rootfs*| head -1)
echo "### 3. FIT"
dumpimage -l $K | grep -vE "^\s*$|Hash|Sign" | head -40
echo "### 4. DTB checks"
dumpimage -T flat_dt -p 1 -o r5.dtb $K >/dev/null; dtc -I dtb -O dts -o r5.dts r5.dtb 2>/dev/null
grep -m2 -E "model|compatible = \"tplink" r5.dts
for n in wifi@c000000 q6v5-wcss rtl8365mb gpio-hog "label = \"wan\"" "rootfs_1" "bootargs-append"; do printf "  %-22s %s\n" "$n" "$(grep -c -- "$n" r5.dts)"; done
grep -A3 "chain1-5g-hog" r5.dts | tr -s '\t' ' ' | head -4
echo "### 5. rootfs"
unsquashfs -q -d rfs $R >/dev/null 2>&1 || true
ls rfs/etc/uci-defaults/ | grep -E "90-r5|network" ; ls rfs/lib/firmware/ath11k/IPQ5018/hw1.0/ rfs/lib/firmware/ath11k/QCN6122/hw1.0/ 2>/dev/null
grep -c "archer-air-r5" rfs/etc/board.d/02_network rfs/lib/upgrade/platform.sh rfs/lib/preinit/09_mount_tp_data rfs/etc/hotplug.d/firmware/11-ath11k-caldata
sha256sum $O/$P-*
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build1 && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build1/
