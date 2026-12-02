#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
echo "### etc/config/ledctrl"; grep -vE "^\s*$" etc/config/ledctrl | head -80
echo "### libledctrl / ledctrl gpio strings"; strings -a usr/bin/ledctrl usr/lib/libledctrl.so | grep -iE "gpio|/sys/class|button|wps|reset|board" | sort -u | head -30
echo "### buttons: hotplug.d/button"; ls etc/hotplug.d/ ; ls etc/hotplug.d/button 2>/dev/null; grep -rn "BUTTON\|wps\|reset" etc/hotplug.d/button 2>/dev/null | head -20
echo "### modules.d"; grep -H . etc/modules.d/* | grep -iE "gpio|button|led" 
