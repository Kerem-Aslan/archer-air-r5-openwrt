#!/bin/bash
# build7b: build7 (NSS) + user-selected packages: diagnostics, WireGuard (ready), usteer.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build7b-nss
cd ~/openwrt-nss
cat >> .config <<'CFG'
CONFIG_PACKAGE_luci-ssl=y
CONFIG_PACKAGE_ethtool=y
CONFIG_PACKAGE_ip-full=y
CONFIG_PACKAGE_ip-bridge=y
CONFIG_PACKAGE_tcpdump-mini=y
CONFIG_PACKAGE_iperf3=y
CONFIG_PACKAGE_htop=y
CONFIG_PACKAGE_kmod-wireguard=y
CONFIG_PACKAGE_wireguard-tools=y
CONFIG_PACKAGE_luci-proto-wireguard=y
CONFIG_PACKAGE_usteer=y
CONFIG_PACKAGE_luci-app-usteer=y
CFG
make defconfig >/dev/null 2>&1
grep -E "^CONFIG_PACKAGE_(luci-ssl|ethtool|ip-full|ip-bridge|tcpdump-mini|iperf3|htop|kmod-wireguard|wireguard-tools|luci-proto-wireguard|usteer|luci-app-usteer)=" .config
echo "== build start $(date +%T)"
make -j16 > ~/r5work/build7b.log 2>&1 || { make -j1 V=s > ~/r5work/build7b-v.log 2>&1 || { echo FAILED; grep -nE "Error|error:" ~/r5work/build7b-v.log | tail -10; exit 1; }; }
echo "== build done $(date +%T)"
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
cp .config $OUT/config.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
python3 /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
echo "== modules.d ath11k (must be empty):"; ls $R/etc/modules.d/ | grep -i ath11k || echo "(none)"
ls $R/usr/bin/htop $R/usr/sbin/ethtool $R/usr/bin/wg $R/sbin/usteerd $R/usr/sbin/tcpdump 2>&1
D=$(ls build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/image-ipq5018-archer-air-r5-v1.dtb)
dtc -I dtb -O dts $D 2>/dev/null | grep -nE "pause|coherent|reg = <0x00 0x40000000 0x00 0x800000>|calibration-variant|label = \"(wan|lan)\"" | head
