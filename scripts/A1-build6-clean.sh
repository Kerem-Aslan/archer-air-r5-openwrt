#!/bin/bash
# build6: clean, AP-only, RAM-lean R5 image on the latest OpenWrt main.
#  - branch r5-clean = r5-port rebased onto origin/main, test overlay removed
#  - DTS: 2 ports (wan/lan), blue/red status LED; 02_network "lan" "wan"
#  - preinit boot guard (4 power cycles -> previous slot) + wait for "lan"
#  - AP image: no firewall/dnsmasq/odhcpd/ppp; zram-swap; perf
#  - personal overlay (untracked files/): AP mode + Wi-Fi first-boot setup
set -e
P=/mnt/d/archer-r5-openwrt/port/clean
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build6-ap-clean
cd ~/openwrt

git fetch -q origin main
git checkout -q r5-port
git branch -f r5-clean r5-port
git checkout -q r5-clean
git rebase -q origin/main
echo "rebased onto $(git rev-parse --short origin/main)"

# drop the old test overlay from the branch
git rm -rq files
rm -rf files

for f in $P/*; do sed -i 's/\r$//' "$f"; done
cp $P/ipq5018-archer-air-r5-v1.dts target/linux/qualcommax/dts/
cp $P/05_tplink_r5_boot_guard target/linux/qualcommax/ipq50xx/base-files/lib/preinit/
install -m755 $P/r5-bootok target/linux/qualcommax/ipq50xx/base-files/etc/init.d/r5-bootok

python3 - <<'PY'
p = "target/linux/qualcommax/ipq50xx/base-files/etc/board.d/02_network"
s = open(p).read()
entry = "\ttplink,archer-air-r5-v1|\\\n"
i = s.index(entry)                      # first one: the 4-LAN-port group
assert s.index('ucidef_set_interfaces_lan_wan "lan1 lan2 lan3 lan4"', i) - i < 80
s = s[:i] + s[i + len(entry):]
old = '\tglinet,gl-x2000)\n\t\tucidef_set_interfaces_lan_wan "lan" "wan"'
new = '\tglinet,gl-x2000|\\\n\ttplink,archer-air-r5-v1)\n\t\tucidef_set_interfaces_lan_wan "lan" "wan"'
assert s.count(old) == 1
s = s.replace(old, new)
open(p, "w").write(s)
print("02_network: OK")
PY

git add -A target
git commit -q -m "qualcommax: ipq50xx: archer-air-r5-v1: two ports, LED colours, boot guard

- only switch ports 0 (wan) and 1 (lan) are wired
- status LED is blue (GPIO22) / red (GPIO11)
- preinit boot guard: after 3 unfinished boots switch tp_boot_idx to the
  other slot (TP-Link U-Boot has no boot counter)
- wait for the DSA lan port before preinit sets up the failsafe network"
git log --oneline -7

# personal AP overlay (ignored by git, never part of the port)
mkdir -p files/etc/uci-defaults files/etc/init.d files/etc/dropbear
install -m755 $P/90-r5-ap-mode files/etc/uci-defaults/90-r5-ap-mode
install -m755 $P/r5-wifi-firstboot files/etc/init.d/r5-wifi-firstboot
tr -d '\r' < /mnt/c/Users/kerem/.ssh/id_ed25519_r5.pub > files/etc/dropbear/authorized_keys
chmod 600 files/etc/dropbear/authorized_keys

# fresh, minimal config: AP only
cp .config ~/r5work/config.build5.bak
cat > .config <<'EOF'
CONFIG_TARGET_qualcommax=y
CONFIG_TARGET_qualcommax_ipq50xx=y
CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_tplink_archer-air-r5-v1=y
# CONFIG_TARGET_ROOTFS_INITRAMFS is not set
# CONFIG_PACKAGE_dnsmasq is not set
# CONFIG_PACKAGE_firewall4 is not set
# CONFIG_PACKAGE_nftables is not set
# CONFIG_PACKAGE_kmod-nft-offload is not set
# CONFIG_PACKAGE_odhcpd-ipv6only is not set
# CONFIG_PACKAGE_ppp is not set
# CONFIG_PACKAGE_ppp-mod-pppoe is not set
# CONFIG_PACKAGE_luci is not set
# CONFIG_PACKAGE_luci-light is not set
# CONFIG_PACKAGE_luci-app-firewall is not set
# CONFIG_PACKAGE_luci-proto-ppp is not set
CONFIG_PACKAGE_luci-base=y
CONFIG_PACKAGE_luci-mod-admin-full=y
CONFIG_PACKAGE_luci-theme-bootstrap=y
CONFIG_PACKAGE_luci-proto-ipv6=y
CONFIG_PACKAGE_luci-app-package-manager=y
CONFIG_PACKAGE_rpcd-mod-rrdns=y
CONFIG_PACKAGE_uhttpd=y
CONFIG_PACKAGE_uhttpd-mod-ubus=y
CONFIG_PACKAGE_zram-swap=y
CONFIG_KERNEL_PERF_EVENTS=y
CONFIG_PACKAGE_perf=y
EOF
make defconfig >/dev/null
echo "== selected (should be y):"
grep -E "^CONFIG_PACKAGE_(luci-base|luci-mod-admin-full|uhttpd|zram-swap|perf|odhcp6c|wpad-basic-mbedtls|kmod-dsa-rtl8365mb|ath11k-firmware-ipq5018-qcn6122|ipq-wifi-tplink_archer-air-r5-v1|uboot-envtools)=" .config || true
echo "== must be absent:"
grep -E "^CONFIG_PACKAGE_(dnsmasq.*|firewall4|nftables.*|odhcpd.*|ppp.*|luci-app-firewall|kmod-nft-.*|kmod-ppp.*)=y" .config || echo "(none)"
grep -E "^CONFIG_KERNEL_PERF_EVENTS" .config

echo "== build start $(date +%T)"
make -j16 download >/dev/null 2>&1 || true
if ! make -j16 > ~/r5work/build6.log 2>&1; then
	echo "== parallel build failed $(date +%T), retrying -j1 V=s"
	make -j1 V=s > ~/r5work/build6-v.log 2>&1 || { echo "BUILD FAILED"; tail -40 ~/r5work/build6-v.log; exit 1; }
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
