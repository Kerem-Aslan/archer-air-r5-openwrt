#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
cat etc/openwrt_release etc/openwrt_version 2>/dev/null; echo
ls lib/firmware 2>/dev/null | head -20; find . -name "q6_fw*" -o -name "*.mdt" -o -name "board-2.bin" -o -name "bdwlan*" | head -20
for f in $(find . -name "q6_fw.b0*" -o -name "q6_fw.mdt" | head -2); do strings -a $f | grep -m3 -E "WLAN\.HK|QC_IMAGE_VERSION|OEM_IMAGE"; done
strings -a lib/modules/4.4.60/qca-nss-drv.ko | grep -m3 -iE "NSS\.|version|11\.[0-9]"
find . -iname "*nss*fw*" -o -iname "qca-nss*.bin" | head; for f in $(find . -iname "qca-nss*.bin" | head -2); do strings -a $f | grep -m2 -E "NSS\.|FW"; done
strings -a lib/modules/4.4.60/wifi_3_0.ko | grep -m5 -E "WLAN\.|CNSS|11\.[0-9]\.|SPF|QSDK"
