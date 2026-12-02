#!/bin/bash
# 1. boot guard: a boot is good with a default route OR any neighbour on the network
#    -> r5-clean, r5-nss (build branches), r5-main-public (series commit 4), r5-pr (PR commit 2)
# 2. regenerate patches/
# 3. build router images (main + NSS) from configs/common-router.config (+ nss + nss-router)
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
D=/mnt/d/archer-r5-openwrt
F=target/linux/qualcommax/ipq50xx/base-files/etc/init.d/r5-bootok
NEW=$(mktemp); tr -d '\r' < $D/port/clean/r5-bootok > $NEW
MSG_GUARD="qualcommax: ipq50xx: archer-air-r5-v1: add a boot guard

TP-Link's U-Boot falls back to the other rootfs slot only when an image
fails to load; a kernel that boots and then hangs or loses its network is
never detected, and without UART the only way back is the stock web
recovery.

Count unfinished boots in the U-Boot environment (r5_bootcount, from
preinit). /etc/init.d/r5-bootok marks a boot good once the box is on a
working network: it has a default route, or a neighbour entry shows that
something on the network talks to it (so a router whose WAN is not set up
yet still counts as good once a client is attached). After three
unfinished boots in a row the next boot switches tp_boot_idx to the other
slot, so power-cycling four times brings back the previous firmware. The
same hook waits for the DSA lan port before preinit sets up the failsafe
network.

Signed-off-by: Kerem Aslan <65618569+Kerem-Aslan@users.noreply.github.com>"

# build branches: plain commit
for T in ~/openwrt ~/openwrt-nss; do
	cd $T; cp $NEW $F; chmod 755 $F
	git add $F; git commit -q -m "archer-air-r5-v1: boot guard also accepts a neighbour on the network" && echo "commit in $T" || true
done

# PR branch: the guard is the last commit -> amend
cd ~/openwrt-nss-pr
cp $NEW $F; chmod 755 $F; git add $F
git commit -q --amend -m "$MSG_GUARD"
git log --oneline -2

# main series: guard is commit 4 of 5 -> rebuild the tail
cd ~/openwrt-pub
c4=$(git log --format=%H -1 --grep='add a boot guard'); c5=$(git rev-parse HEAD)
git reset -q --hard $c4
cp $NEW $F; chmod 755 $F; git add $F; git commit -q --amend -m "$MSG_GUARD"
git cherry-pick $c5 >/dev/null
git log --oneline -5
O=$D/patches/openwrt-main; rm -f $O/*.patch; git format-patch -q origin/main..r5-main-public -o $O
O=$D/patches/openwrt-nss-edma; rm -f $O/*.patch; git -C ~/openwrt format-patch -q nss/c3po-tag-8021q..r5-pr -o $O
ls $D/patches/*/

# router images
DATE=$(date +%Y.%m.%d)
build() {
	local T=$1 FL=$2; shift 2
	cd $T; rm -rf files
	cat "$@" | tr -d '\r' > .config
	make defconfig >/dev/null 2>&1
	echo "== $FL: router packages:"; grep -cE "^CONFIG_PACKAGE_(firewall4|dnsmasq|odhcpd-ipv6only|ppp|ppp-mod-pppoe|luci-app-firewall|luci-ssl)=y" .config
	grep -E "^CONFIG_PACKAGE_(kmod-qca-nss-drv-pppoe|kmod-qca-nss-ecm)=y" .config || true
	make -j16 > ~/r5work/router-$FL.log 2>&1 || make -j1 V=s > ~/r5work/router-$FL-v.log 2>&1 || { echo "$FL FAILED"; tail -20 ~/r5work/router-$FL-v.log; exit 1; }
	local OUT=$D/images/public-$FL-router-$DATE B=bin/targets/qualcommax/ipq50xx
	rm -rf $OUT; mkdir -p $OUT
	cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
	(cd $OUT && sha256sum *.bin > sha256.txt; cat sha256.txt)
	python3 $D/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
	local R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
	ls $R/etc/rc.d | grep -E "firewall|dnsmasq|odhcpd|r5" | tr '\n' ' '; echo
	ls $R/etc/dropbear/authorized_keys $R/etc/uci-defaults/90-r5-ap-mode 2>/dev/null || true
}
build ~/openwrt main $D/configs/common-router.config
build ~/openwrt-nss nss $D/configs/common-router.config $D/configs/nss.config $D/configs/nss-router.config
echo "== done $(date +%T)"
