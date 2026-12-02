#!/bin/bash
# build7c: build7b + kmod-nft-core (ECM needs NETFILTER_FAMILY_BRIDGE = NF_TABLES + NF_TABLES_BRIDGE). No firewall service.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build7c-nss-ecm
cd ~/openwrt-nss
grep -q "^CONFIG_PACKAGE_kmod-nft-core=y" .config || echo "CONFIG_PACKAGE_kmod-nft-core=y" >> .config
make defconfig >/dev/null 2>&1
grep -E "^CONFIG_PACKAGE_(kmod-nft-core|firewall4|nftables)" .config
echo "== build start $(date +%T)"
make -j16 > ~/r5work/build7c.log 2>&1 || { make -j1 V=s > ~/r5work/build7c-v.log 2>&1 || { echo FAILED; grep -nE "Error|error:" ~/r5work/build7c-v.log | tail -10; exit 1; }; }
echo "== build done $(date +%T)"
K=$(ls -d build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/linux-*/ | head -1)
grep -E "CONFIG_NF_TABLES=|NETFILTER_FAMILY_BRIDGE|CONFIG_NF_TABLES_BRIDGE" $K/.config
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/; cp .config $OUT/config.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
python3 /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
