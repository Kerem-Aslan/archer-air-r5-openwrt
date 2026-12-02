#!/bin/bash
# r5-bootok: only mark a boot good once there is a default route. Apply to both trees, rebuild build7b.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
P=/mnt/d/archer-r5-openwrt/port/clean/r5-bootok
for T in ~/openwrt ~/openwrt-nss; do
	cd $T
	F=target/linux/qualcommax/ipq50xx/base-files/etc/init.d/r5-bootok
	tr -d '\r' < $P > $F; chmod +x $F
	git add $F
	git commit -q -m "qualcommax: ipq50xx: archer-air-r5-v1: boot guard needs a default route" && echo "committed in $T"
done
cd ~/openwrt-nss
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build7b-nss
make -j16 > ~/r5work/build7b2.log 2>&1 || { echo FAILED; tail -20 ~/r5work/build7b2.log; exit 1; }
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/; cp .config $OUT/config.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
grep -c "default" build_dir/target-aarch64_cortex-a53_musl/root-qualcommax/etc/init.d/r5-bootok
