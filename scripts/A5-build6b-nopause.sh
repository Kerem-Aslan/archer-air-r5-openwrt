#!/bin/bash
# build6b: build6 without "pause" on the 2.5G trunk (build6: CPU-originated unicast lost in the switch).
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build6b-ap-nopause
cd ~/openwrt
git checkout -q r5-clean
if grep -q "pause;" target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts; then
	git revert --no-edit HEAD >/dev/null
fi
grep -c "pause;" target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts || true
git log --oneline -2
nice -n 5 make -j8 > ~/r5work/build6b.log 2>&1 || { echo FAILED; tail -30 ~/r5work/build6b.log; exit 1; }
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
D=build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/image-ipq5018-archer-air-r5-v1.dtb
dtc -I dtb -O dts $D 2>/dev/null | grep -c pause || true
