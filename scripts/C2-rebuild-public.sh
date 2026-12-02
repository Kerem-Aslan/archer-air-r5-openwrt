#!/bin/bash
# Rebuild both public images from the seed configs in configs/ (same as CI) and check the package set.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
D=/mnt/d/archer-r5-openwrt
DATE=$(date +%Y.%m.%d)
build() {
	local T=$1 FL=$2; shift 2
	cd $T
	rm -rf files; mkdir -p files/etc/uci-defaults
	tr -d '\r' < $D/port/clean/90-r5-ap-mode > files/etc/uci-defaults/90-r5-ap-mode; chmod 755 files/etc/uci-defaults/90-r5-ap-mode
	cat "$@" | tr -d '\r' > .config
	make defconfig >/dev/null 2>&1
	echo "== $FL: forbidden (must be empty):"
	grep -E "^CONFIG_PACKAGE_(firewall|firewall4|nftables|dnsmasq.*|odhcpd.*|ppp|luci-app-firewall|luci-light|luci-ssl)=y" .config || echo "(none)"
	echo "== $FL: required:"
	grep -cE "^CONFIG_PACKAGE_(usteer|kmod-wireguard|px5g-mbedtls|htop|perf|zram-swap|luci-base|ethtool|tcpdump-mini|iperf3)=y" .config
	make -j16 > ~/r5work/pub-$FL.log 2>&1 || make -j1 V=s > ~/r5work/pub-$FL-v.log 2>&1 || { echo "$FL FAILED"; tail -20 ~/r5work/pub-$FL-v.log; exit 1; }
	local OUT=$D/images/public-$FL-ap-$DATE B=bin/targets/qualcommax/ipq50xx
	rm -rf $OUT; mkdir -p $OUT
	cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
	(cd $OUT && sha256sum *.bin > sha256.txt; cat sha256.txt)
	python3 $D/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
	local R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
	echo "-- rootfs: rc.d firewall/dnsmasq (must be empty):"; ls $R/etc/rc.d | grep -E "firewall|dnsmasq|odhcpd" || echo "(none)"
	ls $R/etc/dropbear/authorized_keys $R/etc/init.d/r5-wifi-firstboot 2>/dev/null || true
}
build ~/openwrt main $D/configs/common-ap.config
build ~/openwrt-nss nss $D/configs/common-ap.config $D/configs/nss.config
echo "== done $(date +%T)"
