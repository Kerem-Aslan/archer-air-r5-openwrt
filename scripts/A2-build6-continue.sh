#!/bin/bash
# build6 continuation: fix upstream ipq50xx kernel config (QCOM_CPR4 missing after c120679bf1), build, collect.
set -e
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build6-ap-clean
cd ~/openwrt
F=target/linux/qualcommax/ipq50xx/config-default
grep -q QCOM_CPR4 $F || {
	echo "# CONFIG_QCOM_CPR4 is not set" >> $F
	git add $F
	git commit -q -m "qualcommax: ipq50xx: disable QCOM_CPR4 (missing after CPR driver switch)"
}
grep -n CPR4 $F
echo "== build start $(date +%T)"
if ! make -j16 > ~/r5work/build6.log 2>&1; then
	echo "== parallel build failed $(date +%T), retrying -j1 V=s"
	make -j1 V=s > ~/r5work/build6-v.log 2>&1 || { echo "BUILD FAILED"; grep -nE "Error|error:" ~/r5work/build6-v.log | tail -15; tail -30 ~/r5work/build6-v.log; exit 1; }
fi
echo "== build done $(date +%T)"
B=bin/targets/qualcommax/ipq50xx
mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
cp .config $OUT/config.txt
git log --oneline origin/main..r5-clean > $OUT/commits.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
python3 /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $OUT/*factory.bin || true
R=build_dir/target-aarch64_cortex-a53_musl/root-qualcommax
echo "== rootfs checks"
ls $R/etc/rc.d | grep -E "r5|zram|firewall|dnsmasq|odhcpd" || true
ls $R/lib/preinit | grep r5 || true
ls $R/usr/sbin/dnsmasq $R/sbin/fw4 2>&1 | head -2
ls -la $R/etc/uci-defaults/ | grep r5; ls -la $R/etc/init.d/ | grep r5; ls -la $R/etc/dropbear/
