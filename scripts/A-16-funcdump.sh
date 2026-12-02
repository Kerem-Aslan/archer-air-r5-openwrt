#!/bin/bash
# A-16: dump nvrammanager functions with string annotations
W=~/r5work/A-work; B=${B:-$W/rootfs122/usr/bin/nvrammanager}; D=${D:-$W/nvram122.dis}
python3 -I /mnt/d/archer-r5-openwrt/scripts/A-16-funcdump.py $B $D "$@"
