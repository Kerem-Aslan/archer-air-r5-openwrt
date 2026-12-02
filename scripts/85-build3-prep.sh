#!/bin/bash
# Build #3: Wi-Fi on by default (diagnostic access path), LAN 192.168.10.1, boot log on web,
# plus the two rtl8365mb cold-boot fixes from kuncy7/openwrt-ax55-v1 (src/0001, src/0002).
set -e
cd ~/openwrt
K=/mnt/d/archer-r5-openwrt/tools/openwrt-ax55-v1/src
PD=target/linux/generic/pending-6.18
ls $PD | grep -i rtl8365 || true
for p in 0001-net-dsa-rtl8365mb-wait-out-full-chip-reset.patch 0002-net-dsa-rtl8365mb-let-the-serdes-pll-settle-after-dp-reset.patch; do
  dst=$PD/790-r5-$p; tr -d '\r' < $K/$p > $dst; echo "added $dst"
done
