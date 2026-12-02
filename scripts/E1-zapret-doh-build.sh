#!/bin/bash
# NSS AP image + zapret (nfqws on the bridge) + DoH (https-dns-proxy, bridged DNS redirect).
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
D=/mnt/d/archer-r5-openwrt
T=~/openwrt-nss
DATE=$(date +%Y.%m.%d)
cd $T

for p in zapret ap-doh; do
	n=$p; [ $p = zapret ] && n=zapret-ap
	rm -rf package/$n; mkdir -p package/$n
	cp -r $D/port/$p/. package/$n/
	find package/$n -type f -exec sed -i 's/\r$//' {} +
	chmod 755 package/$n/files/*.init; chmod 755 package/$n/files/*.uci-defaults 2>/dev/null || true
done
rm -rf package/zapret-ap/kernel
cp $D/port/zapret/kernel/*.patch target/linux/qualcommax/patches-6.18/

rm -rf files; mkdir -p files/etc/uci-defaults
tr -d '\r' < $D/port/clean/90-r5-ap-mode > files/etc/uci-defaults/90-r5-ap-mode; chmod 755 files/etc/uci-defaults/90-r5-ap-mode
mkdir -p files/etc/sysctl.d; tr -d '\r' < $D/port/clean/95-r5-lowmem.conf > files/etc/sysctl.d/95-r5-lowmem.conf
cat $D/configs/common-ap.config $D/configs/nss.config $D/configs/zapret.config | tr -d '\r' > .config
make defconfig >/dev/null 2>&1
echo "== forbidden (must be empty):"
grep -E "^CONFIG_PACKAGE_(firewall|firewall4|dnsmasq.*|odhcpd.*|ppp|luci-app-firewall|luci-light|luci-ssl)=y" .config || echo "(none)"
echo "== new:"
grep -E "^CONFIG_PACKAGE_(zapret-ap|ap-doh|https-dns-proxy|luci-app-https-dns-proxy|nftables.*|kmod-nft-(queue|bridge|nat)|kmod-nfnetlink-queue|libnetfilter-queue|curl|kmod-qca-nss-ecm|wpad.*|usteer)=y" .config

make package/zapret-ap/download V=s > ~/r5work/zapret-dl.log 2>&1 || { tail -20 ~/r5work/zapret-dl.log; exit 1; }
make -j16 > ~/r5work/zapret-build.log 2>&1 || make -j1 V=s > ~/r5work/zapret-build-v.log 2>&1 || { echo "FAILED"; grep -nE "error|Error" ~/r5work/zapret-build-v.log | tail -20; tail -30 ~/r5work/zapret-build-v.log; exit 1; }

OUT=$D/images/zapret-nss-ap-$DATE B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
(cd $OUT && sha256sum *.bin > sha256.txt; cat sha256.txt)
python3 $D/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
echo "-- rootfs:"; ls -la $R/opt/zapret/nfq/nfqws $R/etc/init.d/zapret-ap $R/etc/init.d/zapret-ap-l2 $R/etc/init.d/ap-doh $R/usr/sbin/https-dns-proxy
ls $R/etc/rc.d | grep -E "firewall|dnsmasq|odhcpd" || echo "(no firewall/dnsmasq/odhcpd)"
file $R/opt/zapret/nfq/nfqws
cat $R/etc/sysctl.d/95-r5-lowmem.conf | grep -v "^#"
echo "-- defaults (must be off, no resolver):"; grep -E "enabled|^\s*list opt" $R/etc/config/zapret-ap $R/etc/config/ap-doh; wc -c < $R/etc/zapret-ap/hosts-user.txt; ls $R/etc/uci-defaults/
modinfo -p $(find $R/lib/modules -name rtl8365mb.ko) 2>/dev/null || strings $(find $R/lib/modules -name rtl8365mb.ko) | grep -m1 bridge_offload
echo "== done $(date +%T)"
