#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
ls -la etc/config/switch etc/config/network etc/init.d/phyport etc/init.d/switch etc/init.d/qca-ssdk etc/init.d/led etc/init.d/network
echo "zero-size files: $(find . -type f -size 0 | wc -l) / $(find . -type f | wc -l)"
R6=~/r5work/extracted/v1.1.6/rootfs; ls -la $R6/etc/config/network $R6/etc/init.d/phyport $R6/etc/init.d/qca-ssdk 2>&1
echo "1.1.6 zero-size: $(find $R6 -type f -size 0 | wc -l) / $(find $R6 -type f | wc -l)"
