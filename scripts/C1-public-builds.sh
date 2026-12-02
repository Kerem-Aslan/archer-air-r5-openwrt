#!/bin/bash
# Public release prep:
#  1. clean patch series for OpenWrt main (5 grouped commits, no test overlay) -> patches/openwrt-main
#  2. NSS series from the PR branch                                            -> patches/openwrt-nss-edma
#  3. public images (overlay = AP network defaults only; Wi-Fi off, no keys)  -> images/public-*
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
A="Kerem Aslan"; E="65618569+Kerem-Aslan@users.noreply.github.com"; SOB="Signed-off-by: $A <$E>"
D=/mnt/d/archer-r5-openwrt
P=$D/port/clean
DATE=$(date +%Y.%m.%d)

# ---------- 1. clean main series ----------
cd ~/openwrt
W=~/openwrt-pub
git worktree remove --force $W 2>/dev/null || true
git branch -D r5-main-public 2>/dev/null || true
git worktree add -q $W origin/main -b r5-main-public
cd $W
git config user.name "$A"; git config user.email "$E"
take() { for f in "$@"; do mkdir -p "$(dirname "$f")"; git show r5-clean:"$f" > "$f"; done; }
B=target/linux/qualcommax/ipq50xx/base-files
take target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts target/linux/qualcommax/image/ipq50xx.mk \
     scripts/fit-dup-config.sh $B/etc/board.d/02_network $B/etc/hotplug.d/firmware/11-ath11k-caldata \
     $B/lib/preinit/09_mount_tp_data $B/lib/upgrade/platform.sh \
     package/boot/uboot-tools/uboot-envtools/files/qualcommax_ipq50xx package/firmware/ipq-wifi/Makefile \
     package/firmware/ipq-wifi/src/board-tplink_archer-air-r5-v1.ipq5018 package/firmware/ipq-wifi/src/board-tplink_archer-air-r5-v1.qcn6122
chmod +x scripts/fit-dup-config.sh
git add -A; git commit -q -F - <<MSG
qualcommax: ipq50xx: add support for TP-Link Archer Air R5 v1

Hardware:
- SoC: Qualcomm IPQ5018
- RAM: 256 MiB
- Flash: 128 MiB SPI-NAND, dual slot (tp_boot_idx)
- Ethernet: RTL8367S on GMAC1 over 2500base-x, 1x WAN + 1x LAN
- Wi-Fi: IPQ5018 2.4 GHz, QCN6122 5 GHz (user PD 2, reset GPIO 15)
- LED: bi-colour status LED, blue GPIO 22 / red GPIO 11
- Buttons: reset GPIO 25, WPS GPIO 31

Installation: stock web UI (Firmware Update) with factory.bin; the stock
updater checks RSA only for the "Cloud" fw-type and a salted MD5 for any
other (mercusys-fwup). Back to stock: Reset held at power-on (solid red
LED), http://192.168.0.1, official firmware.

$SOB
MSG
take $(git -C ~/openwrt diff --name-only origin/main r5-clean -- target/linux/generic/)
git add -A; git commit -q -F - <<MSG
generic: rtl8365mb: settle the chip and the SerDes after reset

Wait out the full chip reset and let the SerDes PLL settle after the
data-path reset; without this the 2.5G trunk to the IPQ5018 does not
always come up on a cold boot (Archer AX55 v1 / Air R5).

$SOB
MSG
take $(git -C ~/openwrt diff --name-only origin/main r5-clean -- package/kernel/mac80211/)
git add -A; git commit -q -F - <<MSG
mac80211: ath11k: smaller DP rings for 256 MiB IPQ5018 boards

With the default DP ring sizes ath11k allocates ~77 MB of host memory
for the IPQ5018 + QCN6122 pair and a 256 MiB board runs out of memory.
Reduce the TX completion, REO, RXDMA and monitor rings.

Not upstreamable as is (applies to every ath11k device); kept here for
the Archer Air R5.

$SOB
MSG
take $B/lib/preinit/05_tplink_r5_boot_guard $B/etc/init.d/r5-bootok
chmod +x $B/etc/init.d/r5-bootok
git add -A; git commit -q -F - <<MSG
qualcommax: ipq50xx: archer-air-r5-v1: add a boot guard

TP-Link's U-Boot falls back to the other slot only when an image fails
to load. Count unfinished boots in the U-Boot env from preinit; a boot is
marked good once there is a default route. After three unfinished boots
the next one switches tp_boot_idx, so four power cycles bring back the
previous firmware.

$SOB
MSG
take target/linux/qualcommax/ipq50xx/config-default
git add -A; git commit -q -F - <<MSG
qualcommax: ipq50xx: disable QCOM_CPR4

The CPR driver switch left the symbol unset for ipq50xx, which stops the
kernel build at an interactive prompt.

$SOB
MSG
echo "== tree identical to the tested r5-clean? (empty = yes)"
git diff --stat r5-clean r5-main-public
O=$D/patches/openwrt-main
rm -rf $O; mkdir -p $O
git format-patch -q origin/main..r5-main-public -o $O
git rev-parse origin/main > $O/BASE
ls $O

# ---------- 2. NSS series ----------
O=$D/patches/openwrt-nss-edma
rm -rf $O; mkdir -p $O
git -C ~/openwrt format-patch -q nss/c3po-tag-8021q..r5-pr -o $O
git -C ~/openwrt rev-parse nss/c3po-tag-8021q > $O/BASE
echo "kuncy7/openwrt-nss-edma branch c3po-tag-8021q (PR kuncy7/openwrt-nss-edma#99)" > $O/UPSTREAM
ls $O

# ---------- 3. public images ----------
pub_overlay() { rm -rf files; mkdir -p files/etc/uci-defaults; tr -d '\r' < $P/90-r5-ap-mode > files/etc/uci-defaults/90-r5-ap-mode; chmod 755 files/etc/uci-defaults/90-r5-ap-mode; }
collect() {
	local OUT=$1; local B=bin/targets/qualcommax/ipq50xx
	rm -rf $OUT; mkdir -p $OUT
	cp $B/*archer-air-r5-v1*factory.bin $B/*archer-air-r5-v1*sysupgrade.bin $OUT/
	(cd $OUT && sha256sum *.bin > sha256.txt; cat sha256.txt)
	python3 $D/scripts/r5fwup.py validate $OUT/*factory.bin | tail -1
	local R=$(ls -d build_dir/target-aarch64_cortex-a53_musl/root-qualcommax* | head -1)
	echo "-- secrets check (should print nothing):"
	ls $R/etc/dropbear/authorized_keys $R/etc/init.d/r5-wifi-firstboot 2>/dev/null || true
	grep -rIl "ZnomtXX" $R/etc 2>/dev/null || true
}
cd ~/openwrt
git checkout -q r5-clean
pub_overlay
echo "== main build start $(date +%T)"
make -j16 > ~/r5work/pub-main.log 2>&1 || { echo "MAIN FAILED"; tail -20 ~/r5work/pub-main.log; exit 1; }
collect $D/images/public-main-ap-$DATE

cd ~/openwrt-nss
pub_overlay
echo "== nss build start $(date +%T)"
make -j16 > ~/r5work/pub-nss.log 2>&1 || { echo "NSS FAILED"; tail -20 ~/r5work/pub-nss.log; exit 1; }
collect $D/images/public-nss-ap-$DATE
echo "== done $(date +%T)"
