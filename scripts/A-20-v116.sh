#!/bin/bash
# A-20: same xref/funcdump on v1.1.6 nvrammanager (for contrast with 1.2.2)
export W=~/r5work/A-work B=$HOME/r5work/extracted/v1.1.6/rootfs/usr/bin/nvrammanager D=$HOME/r5work/A-work/nvram116.dis
[ -s $D ] || arm-linux-gnueabi-objdump -d $B > $D
if [ "$1" = xref ]; then shift; python3 -I /mnt/d/archer-r5-openwrt/scripts/A-14-xref.py $B $D "$@"
else python3 -I /mnt/d/archer-r5-openwrt/scripts/A-16-funcdump.py $B $D "$@"; fi
