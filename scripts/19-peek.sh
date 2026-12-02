#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
xxd etc/config/network | head -5; file etc/config/network etc/init.d/qca-ssdk etc/init.d/phyport
R6=~/r5work/extracted/v1.1.6/rootfs; echo "--- 1.1.6"; file $R6/etc/config/network; head -c 300 $R6/etc/config/network
