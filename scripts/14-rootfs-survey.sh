#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs
cd $R; ls; echo; cat etc/openwrt_release etc/openwrt_version 2>/dev/null; ls etc/ | head -80 | tr '\n' ' '; echo
echo "### lib/modules"; ls lib/modules/*/ | head -100 | tr '\n' ' '; echo
echo "### switch/phy hints"; grep -rIl -iE "rtl8367|rtl836|qca8081|qca8337|ar8031|aqr|8211|yt8521|rtk_" etc lib sbin usr/sbin 2>/dev/null | head -20
ls lib/modules/*/ | grep -iE "rtl|8367|ssdk|qca|phy|switch"
