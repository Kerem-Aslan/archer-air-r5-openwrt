#!/bin/bash
# NSS build for the Archer Air R5 v1 on kuncy7/openwrt-nss-edma (c3po-tag-8021q).
# R5 is added next to the Archer AX58 v2 (same AX5x 256 MB board), with its own
# DTS (port/nss), board files, FIT config names, mercusys-fwup factory image,
# boot guard and the AP overlay. Wi-Fi offload on, NSS 256M profile (low, fw 12.2).
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
N=~/openwrt-nss
M=~/openwrt
P=/mnt/d/archer-r5-openwrt/port
OUT=/mnt/d/archer-r5-openwrt/images/openwrt-build7-nss
cd $N
git config user.name r5-port; git config user.email r5-port@localhost

if ! grep -q archer-air-r5 target/linux/qualcommax/image/ipq50xx.mk; then
tr -d '\r' < $P/nss/ipq5018-archer-air-r5-v1.dts > target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
mkdir -p package/firmware/ipq-wifi/src
cp $M/package/firmware/ipq-wifi/src/board-tplink_archer-air-r5-v1.* package/firmware/ipq-wifi/src/
git -C $M show r5-clean:scripts/fit-dup-config.sh > scripts/fit-dup-config.sh; chmod +x scripts/fit-dup-config.sh
tr -d '\r' < $P/clean/05_tplink_r5_boot_guard > target/linux/qualcommax/ipq50xx/base-files/lib/preinit/05_tplink_r5_boot_guard
tr -d '\r' < $P/clean/r5-bootok > target/linux/qualcommax/ipq50xx/base-files/etc/init.d/r5-bootok
chmod +x target/linux/qualcommax/ipq50xx/base-files/etc/init.d/r5-bootok
git -C $M show r5-clean:target/linux/qualcommax/image/ipq50xx.mk > /tmp/r5-main-ipq50xx.mk

python3 - <<'PY'
import re
R5 = "tplink,archer-air-r5-v1"
def edit(path, pairs):
    s = open(path).read()
    for old, new, cnt in pairs:
        n = s.count(old)
        assert n == cnt, f"{path}: expected {cnt} x {old!r}, found {n}"
        s = s.replace(old, new)
    open(path, "w").write(s)
    print("ok", path)

B = "target/linux/qualcommax/ipq50xx/base-files"
# 02_network: own "lan" "wan" case at the top of the interfaces switch; MAC case with the AX5x boards
p = f"{B}/etc/board.d/02_network"
s = open(p).read()
i = s.index("\tcase $board in\n") + len("\tcase $board in\n")
s = s[:i] + f'\t{R5})\n\t\tucidef_set_interfaces_lan_wan "lan" "wan"\n\t\t;;\n' + s[i:]
open(p, "w").write(s)
edit(p, [("\tmercusys,mr80x-v2|\\\n\ttplink,archer-ax53-v2|\\\n",
          f"\tmercusys,mr80x-v2|\\\n\t{R5}|\\\n\ttplink,archer-ax53-v2|\\\n", 1)])
edit(f"{B}/etc/hotplug.d/firmware/11-ath11k-caldata",
     [("\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2)\n\t\tcaldata_extract",
       f"\t{R5}|\\\n\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2)\n\t\tcaldata_extract", 2)])
edit(f"{B}/lib/upgrade/platform.sh",
     [("\ttplink,archer-ax53-v2|\\\n\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2|\\\n\ttplink,eap650",
       f"\t{R5}|\\\n\ttplink,archer-ax53-v2|\\\n\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2|\\\n\ttplink,eap650", 1)])
edit(f"{B}/lib/preinit/09_mount_tp_data",
     [("mercusys,mr80x-v2|tplink,archer-ax53-v2|", f"mercusys,mr80x-v2|{R5}|tplink,archer-ax53-v2|", 1)])
edit("package/boot/uboot-tools/uboot-envtools/files/qualcommax_ipq50xx",
     [("ruijie,rg-ma3063|\\\ntplink,archer-ax53-v2|\\\n", f"ruijie,rg-ma3063|\\\n{R5}|\\\ntplink,archer-ax53-v2|\\\n", 1)])
edit("package/firmware/ipq-wifi/Makefile",
     [("\ttplink_archer-ax58-v2 \\\n", "\ttplink_archer-air-r5-v1 \\\n\ttplink_archer-ax58-v2 \\\n", 1),
      ("$(eval $(call generate-ipq-wifi-package,tplink_archer-ax58-v2,TP-Link Archer AX58 v2))",
       "$(eval $(call generate-ipq-wifi-package,tplink_archer-air-r5-v1,TP-Link Archer Air R5 v1))\n"
       "$(eval $(call generate-ipq-wifi-package,tplink_archer-ax58-v2,TP-Link Archer AX58 v2))", 1)])
# nss-dwmac.defaults: same switch as the AX5x boards (dsa topology is picked first anyway)
edit("package/nss/nss-tools/files/nss-dwmac.defaults",
     [("\ttplink,archer-ax53-v2|\\\n\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2)\n",
       f"\t{R5}|\\\n\ttplink,archer-ax53-v2|\\\n\ttplink,archer-ax55-v1|\\\n\ttplink,archer-ax58-v2)\n", 1)])
# image: Build/tplink-fit-configs + Device block from the main-tree port
src = open("/tmp/r5-main-ipq50xx.mk").read()
blk = src[src.index("define Build/tplink-fit-configs"):]
blk = blk[:blk.index("TARGET_DEVICES += tplink_archer-air-r5-v1\n") + len("TARGET_DEVICES += tplink_archer-air-r5-v1\n")]
p = "target/linux/qualcommax/image/ipq50xx.mk"
s = open(p).read()
anchor = "define Device/tplink_archer-ax58-v2\n"
assert s.count(anchor) == 1 and "define Build/mercusys-fwup" in s
s = s.replace(anchor, blk + "\n" + anchor)
open(p, "w").write(s)
print("ok", p)
PY

git add -A target package scripts
git commit -q -m "qualcommax: ipq50xx: add TP-Link Archer Air R5 v1 (AX5x 256M board, 2 ports)"
fi
git log --oneline -2

# AP overlay (untracked)
rm -rf files; mkdir -p files/etc/uci-defaults files/etc/init.d files/etc/dropbear
install -m755 <(tr -d '\r' < $P/clean/90-r5-ap-mode) files/etc/uci-defaults/90-r5-ap-mode
install -m755 <(tr -d '\r' < $P/clean/r5-wifi-firstboot) files/etc/init.d/r5-wifi-firstboot
tr -d '\r' < /mnt/c/Users/kerem/.ssh/id_ed25519_r5.pub > files/etc/dropbear/authorized_keys; chmod 600 files/etc/dropbear/authorized_keys

cat > .config <<'EOF'
CONFIG_TARGET_qualcommax=y
CONFIG_TARGET_qualcommax_ipq50xx=y
CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_tplink_archer-air-r5-v1=y
# CONFIG_TARGET_ROOTFS_INITRAMFS is not set
CONFIG_PACKAGE_nss-tools-dwmac=y
CONFIG_PACKAGE_nss-firmware=y
CONFIG_NSS_FIRMWARE_VERSION_12_2=y
CONFIG_NSS_MEM_PROFILE_LOW=y
CONFIG_NSS_DRV_VLAN_ENABLE=y
CONFIG_PACKAGE_kmod-qca-nss-drv-netlink=y
CONFIG_PACKAGE_nssinfo=y
CONFIG_PACKAGE_libnl-nss=y
CONFIG_PACKAGE_MAC80211_NSS_SUPPORT=y
CONFIG_ATH11K_NSS_SUPPORT=y
CONFIG_NSS_DRV_WIFIOFFLOAD_ENABLE=y
CONFIG_NSS_DRV_WIFI_EXT_VDEV_ENABLE=y
CONFIG_PACKAGE_iperf3=y
CONFIG_PACKAGE_ip-full=y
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
make defconfig >/dev/null 2>&1
echo "== NSS / device symbols:"
grep -E "^CONFIG_(PACKAGE_(nss-tools-dwmac|nss-firmware.*|kmod-qca-nss-drv|kmod-qca-nss-ecm|kmod-ath11k.*|ipq-wifi-tplink_archer-air-r5-v1|ath11k-firmware.*|kmod-dsa-rtl8365mb)|ATH11K_NSS_SUPPORT|NSS_DRV_WIFIOFFLOAD_ENABLE|NSS_MEM_PROFILE_LOW|NSS_FIRMWARE_VERSION_12_2)=" .config
echo "== must be absent:"; grep -E "^CONFIG_PACKAGE_(dnsmasq.*|firewall4|odhcpd.*|ppp|luci-app-firewall)=y" .config || echo "(none)"

echo "== build start $(date +%T)"
make -j16 download > ~/r5work/build7-dl.log 2>&1 || true
if ! make -j16 > ~/r5work/build7.log 2>&1; then
	echo "== parallel build failed $(date +%T), retrying -j1 V=s"
	make -j1 V=s > ~/r5work/build7-v.log 2>&1 || { echo "BUILD FAILED"; grep -nE "Error|error:" ~/r5work/build7-v.log | tail -15; tail -40 ~/r5work/build7-v.log; exit 1; }
fi
echo "== build done $(date +%T)"
B=bin/targets/qualcommax/ipq50xx
rm -rf $OUT; mkdir -p $OUT
cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
cp .config $OUT/config.txt
(cd $OUT && sha256sum *.bin) | tee $OUT/sha256.txt
python3 /mnt/d/archer-r5-openwrt/scripts/r5fwup.py validate $OUT/*factory.bin || true
R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
ls $R/etc/rc.d | grep -E "r5|zram|nss|firewall|dnsmasq" || true
ls $R/lib/firmware/ | head -20
