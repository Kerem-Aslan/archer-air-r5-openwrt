#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; D=/mnt/d/archer-r5-openwrt/extracted/v1.2.2
mkdir -p $D/bdf $D/rootfs-selected
ls -R $R/EU | head -20
cp -u $R/lib/firmware/IPQ5018/WIFI_FW/bdwlan.b24 $D/bdf/ipq5018-bdwlan.b24.default
cp -u $R/lib/firmware/IPQ5018/WIFI_FW/qcn6122/bdwlan.b60 $D/bdf/qcn6122-bdwlan.b60.default
for d in $R/EU/*/lib/firmware/IPQ5018/WIFI_FW; do t=$(basename $(dirname $(dirname $(dirname $(dirname $d))))); cp -u $d/bdwlan.b24 $D/bdf/ipq5018-bdwlan.b24.EU-$t; cp -u $d/qcn6122/bdwlan.b60 $D/bdf/qcn6122-bdwlan.b60.EU-$t; done
md5sum $D/bdf/*
cp -u $R/etc/partition_config/partition-table $R/etc/partition_config/product-info $R/etc/partition_config/soft-version $R/etc/iplatform.config $D/rootfs-selected/
