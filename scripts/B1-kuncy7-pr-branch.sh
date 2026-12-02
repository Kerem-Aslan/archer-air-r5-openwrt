#!/bin/bash
# Build the PR branch for kuncy7/openwrt-nss-edma (c3po-tag-8021q) from the tested r5-nss branch:
#  commit 1: device support (DTS, image, base-files, envtools, ipq-wifi board files in files/, 256m CI group)
#  commit 2: R5 boot guard (separate, so it can be dropped on its own)
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
A="Kerem Aslan"; E="65618569+Kerem-Aslan@users.noreply.github.com"
cd ~/openwrt
git fetch -q nss c3po-tag-8021q
W=~/openwrt-nss-pr
git worktree remove --force $W 2>/dev/null || true
git branch -D r5-pr 2>/dev/null || true
git worktree add -q $W nss/c3po-tag-8021q -b r5-pr
cd $W
git config user.name "$A"; git config user.email "$E"
echo "base: $(git log -1 --format='%h %cs %s')"

# device files from the tested branch, without the boot guard and without nss-dwmac.defaults
DEV="target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
target/linux/qualcommax/image/ipq50xx.mk
scripts/fit-dup-config.sh
target/linux/qualcommax/ipq50xx/base-files/etc/board.d/02_network
target/linux/qualcommax/ipq50xx/base-files/etc/hotplug.d/firmware/11-ath11k-caldata
target/linux/qualcommax/ipq50xx/base-files/lib/preinit/09_mount_tp_data
target/linux/qualcommax/ipq50xx/base-files/lib/upgrade/platform.sh
package/boot/uboot-tools/uboot-envtools/files/qualcommax_ipq50xx
package/firmware/ipq-wifi/Makefile"
# take r5-nss versions only if the base did not move under them (else re-apply by hand)
for f in $DEV; do
	if git diff --quiet nss/c3po-tag-8021q $(git -C ~/openwrt-nss merge-base r5-nss nss/c3po-tag-8021q) -- "$f" 2>/dev/null; then
		git show r5-nss:"$f" > "$f"
	else
		echo "BASE MOVED: $f - applying the r5-nss diff as a patch"
		git -C ~/openwrt-nss diff $(git -C ~/openwrt-nss merge-base r5-nss nss/c3po-tag-8021q) r5-nss -- "$f" | git apply -3
	fi
done
chmod +x scripts/fit-dup-config.sh
mkdir -p package/firmware/ipq-wifi/files
for x in ipq5018 qcn6122; do git show r5-nss:package/firmware/ipq-wifi/src/board-tplink_archer-air-r5-v1.$x > package/firmware/ipq-wifi/files/board-tplink_archer-air-r5-v1.$x; done
grep -q "archer-ax58-v2=y" .github/ci/ipq50xx/256m.config
sed -i 's/^\(CONFIG_TARGET_DEVICE_qualcommax_ipq50xx_DEVICE_tplink_archer-ax58-v2=y\)$/CONFIG_TARGET_DEVICE_qualcommax_ipq50xx_DEVICE_tplink_archer-air-r5-v1=y\n\1/' .github/ci/ipq50xx/256m.config
grep -n "archer-air-r5" .github/ci/ipq50xx/256m.config

git add -A
git commit -q -F - <<'MSG'
qualcommax: ipq50xx: add support for TP-Link Archer Air R5 v1

Hardware:
- SoC: Qualcomm IPQ5018
- RAM: 256 MiB
- Flash: 128 MiB SPI-NAND
- Ethernet: RTL8367S switch on GMAC1 over 2500base-x, 1x WAN + 1x LAN
  (switch ports 0 and 1)
- Wi-Fi: IPQ5018 2.4 GHz, QCN6122 5 GHz (user PD 2, reset GPIO 15)
- LED: one bi-colour status LED, blue (GPIO 22) and red (GPIO 11)
- Buttons: reset (GPIO 25), WPS (GPIO 31)
- No USB

The board is the Archer AX5x 256 MB design (same partition layout,
tp_data, A/B boot through tp_boot_idx) with two jacks. Stock drives
GPIO 17 low and GPIO 38 high ("chain0_5g"/"chain1_5g"); kept as hogs.
256 MB settings as on the AX58 v2: NSS region 8 MiB, coherent_pool=512K,
ath11k firmware memory mode 2 on both radios. Board data from the EU
stock firmware (1.2.2).

The stock U-Boot picks the FIT configuration by machine id; the kernel
FIT carries config@mp03.3-c3 plus copies named config@mp03.3 and
config@mp03.3-c2 (scripts/fit-dup-config.sh).

Installation, no UART needed: the stock web UI (Firmware Update, tested
on 1.2.2) accepts factory.bin. Its updater verifies RSA only for the
"Cloud" fw-type; any other fw-type is checked with a salted MD5, which
mercusys-fwup writes (same mechanism as the Mercusys MR80X v2).

Back to stock: hold Reset while powering on until the LED is solid red,
PC at 192.168.0.10, upload the official firmware at http://192.168.0.1
(RSA-checked, OpenWrt images are refused).

Tested on hardware (EU unit): DSA with rtl8365mb-8021q, topology dsa,
NSS wired plane + ECM up, Wi-Fi offload on both radios, 5 GHz HE160.
Phone speedtest through the AP: 930 Mbit/s down at ~10 % CPU
(363 Mbit/s at 100 % CPU without NSS). MemAvailable ~39 MB idle.

Signed-off-by: Kerem Aslan <65618569+Kerem-Aslan@users.noreply.github.com>
MSG

# commit 2: boot guard
B=target/linux/qualcommax/ipq50xx/base-files
git show r5-nss:$B/lib/preinit/05_tplink_r5_boot_guard > $B/lib/preinit/05_tplink_r5_boot_guard
git show r5-nss:$B/etc/init.d/r5-bootok > $B/etc/init.d/r5-bootok
chmod +x $B/etc/init.d/r5-bootok
git add -A
git commit -q -F - <<'MSG'
qualcommax: ipq50xx: archer-air-r5-v1: add a boot guard

TP-Link's U-Boot falls back to the other rootfs slot only when an image
fails to load; a kernel that boots and then hangs or loses its network is
never detected, and without UART the only way back is the stock web
recovery.

Count unfinished boots in the U-Boot environment (r5_bootcount, from
preinit). /etc/init.d/r5-bootok marks a boot good once the box has a
default route (DHCP lease from the main router or the WAN). After three
unfinished boots in a row the next boot switches tp_boot_idx to the other
slot, so power-cycling four times brings back the previous firmware.
The same hook waits for the DSA lan port before preinit sets up the
failsafe network.

Signed-off-by: Kerem Aslan <65618569+Kerem-Aslan@users.noreply.github.com>
MSG
git log --format='%h %an <%ae> %s' -3
git diff --stat nss/c3po-tag-8021q..r5-pr | tail -20
# sanity: same tree content as the tested branch for the device files
for f in $DEV; do git diff --quiet r5-nss r5-pr -- "$f" || echo "DIFFERS from tested r5-nss: $f"; done
