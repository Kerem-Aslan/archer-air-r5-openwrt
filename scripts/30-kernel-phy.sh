#!/bin/bash
K=~/r5work/extracted/v1.2.2/Image; K6=~/r5work/extracted/v1.1.6/Image
for k in $K $K6; do echo "=== $k"
strings -a $k | grep -iE "rtl8367|rtl836|rtk_|8367c|qca8081|qca8337|qca8075|ar8031|ar8033|malibu|aquantia|yt85|motorcomm|realtek|/proc/driver|ssdk|hsgmii|sgmii" | sort -u | head -40
done
echo "### SSDK module strings (qca-ssdk.ko) hint"
strings -a ~/r5work/extracted/v1.2.2/rootfs-ubifs/lib/modules/4.4.60/qca-ssdk.ko | grep -iE "rtl|8367|qca8081|8337|malibu|aquantia|phy_id|PHY_ID" | sort -u | head -20
