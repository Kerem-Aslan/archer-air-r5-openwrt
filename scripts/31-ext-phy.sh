#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
grep -rIn -iE "8221|8367|ext_switch|switch_ext|rtl_|/proc/driver" etc lib sbin usr/sbin usr/bin usr/lib/lua 2>/dev/null | grep -v "^Binary" | head -25
echo "### modules.d ssdk/nss-dp params"; grep -H . etc/modules.d/* 2>/dev/null | grep -iE "ssdk|nss|dp" | head
echo "### strings ssdk: rtl8221b/rtl8367 init conditions"
strings -a lib/modules/4.4.60/qca-ssdk.ko | grep -iE "rtl8221|rtl8367|rtk|8221b|realtek|mdio_addr|switch_type|ext_phy|dts.*rtl" | sort -u | head -30
echo "### product/profile hints"; grep -rIl -iE "wan_port|lan_port|port_num|eth_num|portnum" etc/profile.d 2>/dev/null | head; ls etc/profile.d | head -30
