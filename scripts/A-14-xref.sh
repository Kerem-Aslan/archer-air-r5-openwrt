#!/bin/bash
# A-14: disassemble nvrammanager and cross-reference key strings
W=~/r5work/A-work; B=${B:-$W/rootfs122/usr/bin/nvrammanager}; D=${D:-$W/nvram122.dis}
[ -s $D ] || arm-linux-gnueabi-objdump -d $B > $D
python3 -I /mnt/d/archer-r5-openwrt/scripts/A-14-xref.py $B $D "$@"
