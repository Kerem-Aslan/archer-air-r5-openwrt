#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
O=~/openwrt/bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
V=~/r5work/verify2; rm -rf $V; mkdir -p $V; cd $V
python3 -I /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $O/$P-squashfs-factory.bin --extract-ubi fw.ubi | tail -1
ubireader_extract_images -o vols fw.ubi >/dev/null; K=$(ls vols/*/*kernel*)
dumpimage -l $K | grep -c "Configuration [0-9]"
dumpimage -T flat_dt -p 1 -o r5.dtb $K >/dev/null
for n in /soc@0/wifi@c000000 /soc@0/remoteproc@cd00000; do echo "$n status=$(fdtget r5.dtb $n status 2>&1)"; done
fdtget -t s r5.dtb /soc@0/wifi@c000000 qcom,calibration-variant; fdtget r5.dtb /soc@0/remoteproc@cd00000 boot-args
cmp -s $O/$P-squashfs-factory.bin /mnt/d/archer-r5-openwrt/images/openwrt-build1/$P-squashfs-factory.bin && echo "SAME AS BUILD1 (!)" || echo "differs from build1 (ok)"
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build2-wifi && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build2-wifi/
sha256sum /mnt/d/archer-r5-openwrt/images/openwrt-build*/*factory.bin | sed 's#/mnt/d/archer-r5-openwrt/##'
