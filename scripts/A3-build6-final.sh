#!/bin/bash
# build6 final: clean PATH (Windows entries break find -execdir), add pause to the R5 DTS, build, collect.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
P=/mnt/d/archer-r5-openwrt/port/clean
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build6-ap-clean
cd ~/openwrt
tr -d '\r' < $P/ipq5018-archer-air-r5-v1.dts > target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
if ! git diff --quiet target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts; then
	git add target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
	git commit -q -m "qualcommax: ipq50xx: archer-air-r5-v1: enable pause on the 2.5G trunk"
fi
grep -c "pause;" target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
echo "== build start $(date +%T)"
if ! make -j16 > ~/r5work/build6.log 2>&1; then
	echo "== parallel build failed $(date +%T), retrying -j1 V=s"
	make -j1 V=s > ~/r5work/build6-v.log 2>&1 || { echo "BUILD FAILED"; grep -nE "Error|error:" ~/r5work/build6-v.log | tail -15; tail -30 ~/r5work/build6-v.log; exit 1; }
fi
echo "== build done $(date +%T)"
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
cp .config $OUT/config.txt
git log --oneline origin/main..r5-clean > $OUT/commits.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
ls -la $OUT
python3 /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $OUT/*factory.bin || true
R=build_dir/target-aarch64_cortex-a53_musl/root-qualcommax
echo "== rootfs checks"
ls $R/etc/rc.d | grep -E "r5|zram|firewall|dnsmasq|odhcpd" || true
ls $R/lib/preinit | grep r5 || true
ls $R/usr/sbin/dnsmasq $R/sbin/fw4 2>&1 | head -2
ls -la $R/etc/uci-defaults/ | grep r5; ls -la $R/etc/init.d/ | grep r5; ls -la $R/etc/dropbear/
# DTB check
D=$(ls build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/image-ipq5018-archer-air-r5-v1.dtb)
dtc -I dtb -O dts $D 2>/dev/null | grep -nE "pause|label = \"(wan|lan)\"|blue|red|coherent" | head
