#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
for f in etc/config/switch etc/config/network etc/config/portspeed etc/init.d/phyport etc/init.d/switch etc/init.d/qca-ssdk; do echo "##### $f"; grep -vE "^\s*#|^\s*$" $f | head -70; done
