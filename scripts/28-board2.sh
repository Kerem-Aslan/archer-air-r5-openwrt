#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
echo "### lib/upgrade/platform.sh (air_r5 context)"; grep -n -i -B3 -A12 "air_r5" lib/upgrade/platform.sh | head -60
echo "### lib/wifi/tplink.sh"; grep -n -i -B2 -A8 "air_r5" lib/wifi/tplink.sh | head -40
echo "### ledctrl/gpio configs"; ls etc/ledctrl* etc/led* usr/sbin/ledctrl 2>/dev/null; find . -iname "*led*" -type f | grep -v www | head -30
echo "### strings ledctrl gpio"; strings -a usr/sbin/ledctrl 2>/dev/null | grep -iE "gpio|board|air|r5|wps|reset" | head -30
