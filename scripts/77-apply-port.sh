#!/bin/bash
# Apply the Archer Air R5 v1 port to ~/openwrt (branch r5-port) and export it as a patch.
set -e
P=/mnt/d/archer-r5-openwrt/port
cd ~/openwrt
git checkout -q -B r5-port
T=target/linux/qualcommax
B=$T/ipq50xx/base-files

# 1. DTS + FIT helper + Wi-Fi board files
cp $P/ipq5018-archer-air-r5-v1.dts $T/dts/
install -m 0755 $P/fit-dup-config.sh scripts/fit-dup-config.sh
mkdir -p package/firmware/ipq-wifi/src
cp $P/ipq-wifi/board-tplink_archer-air-r5-v1.* package/firmware/ipq-wifi/src/

python3 -I - <<'PY'
import re
def edit(path, old, new, count=1):
    s = open(path).read()
    assert s.count(old) >= 1, (path, old)
    s = s.replace(old, new, count)
    open(path, "w").write(s)

T = "target/linux/qualcommax"
B = T + "/ipq50xx/base-files"

# 2. image recipe
edit(T + "/image/ipq50xx.mk", "define Device/tplink_eap650-outdoor-v1\n", r"""define Build/tplink-fit-configs
	$(TOPDIR)/scripts/fit-dup-config.sh $@ $(1)
endef

define Device/tplink_archer-air-r5-v1
	$(call Device/FitImageLzma)
	$(call Device/UbiFit)
	DEVICE_VENDOR := TP-Link
	DEVICE_MODEL := Archer Air R5
	DEVICE_VARIANT := v1
	DEVICE_DTS_CONFIG := config@mp03.3-c3
	KERNEL = kernel-bin | lzma | fit lzma $$(KDIR)/image-$$(DEVICE_DTS).dtb | \
		tplink-fit-configs config@mp03.3 config@mp03.3-c2
	SOC := ipq5018
	BLOCKSIZE := 128k
	PAGESIZE := 2048
	IMAGE_SIZE := 43008k
	NAND_SIZE := 128m
	DEVICE_PACKAGES := ath11k-firmware-ipq5018-qcn6122 \
		ipq-wifi-tplink_archer-air-r5-v1 \
		kmod-dsa-rtl8365mb
	IMAGES += factory.bin
	IMAGE/factory.bin := append-ubi | check-size | mercusys-fwup ArcherAirR5
	MERCUSYS_SUPPORT_STRING := SupportList:\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:55530000}\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:45550000}\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:4A500000}\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:41550000}\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:43410000}\n \
		{product_name:Archer Air R5,product_ver:1.0.0,special_id:4B520000}\n
endef
TARGET_DEVICES += tplink_archer-air-r5-v1

define Device/tplink_eap650-outdoor-v1
""")

# 3. base-files: R5 behaves like the AX55 v1 (same tp_data, ART offsets, dual slot)
edit(B + "/etc/board.d/02_network", "\ttplink,archer-ax55-v1|\\\n\tzyxel,scr50axe)",
     "\ttplink,archer-air-r5-v1|\\\n\ttplink,archer-ax55-v1|\\\n\tzyxel,scr50axe)")
edit(B + "/etc/board.d/02_network", "\tmercusys,mr80x-v2|\\\n\ttplink,archer-ax55-v1)",
     "\tmercusys,mr80x-v2|\\\n\ttplink,archer-air-r5-v1|\\\n\ttplink,archer-ax55-v1)")
edit(B + "/etc/hotplug.d/firmware/11-ath11k-caldata", "\ttplink,archer-ax55-v1)",
     "\ttplink,archer-air-r5-v1|\\\n\ttplink,archer-ax55-v1)", count=2)
edit(B + "/lib/upgrade/platform.sh", "\ttplink,archer-ax55-v1|\\\n",
     "\ttplink,archer-air-r5-v1|\\\n\ttplink,archer-ax55-v1|\\\n")
edit(B + "/lib/preinit/09_mount_tp_data", "mercusys,mr80x-v2|tplink,archer-ax55-v1) ;;",
     "mercusys,mr80x-v2|tplink,archer-air-r5-v1|tplink,archer-ax55-v1) ;;")

# 4. ipq-wifi package
M = "package/firmware/ipq-wifi/Makefile"
edit(M, "\ttplink_archer-ax55-v1 \\\n", "\ttplink_archer-air-r5-v1 \\\n\ttplink_archer-ax55-v1 \\\n")
edit(M, "$(eval $(call generate-ipq-wifi-package,tplink_archer-ax55-v1,TP-Link Archer AX55 v1))\n",
     "$(eval $(call generate-ipq-wifi-package,tplink_archer-air-r5-v1,TP-Link Archer Air R5 v1))\n"
     "$(eval $(call generate-ipq-wifi-package,tplink_archer-ax55-v1,TP-Link Archer AX55 v1))\n")
print("edits applied")
PY

# sanity: case-statement syntax of edited shell files
for f in $B/etc/board.d/02_network $B/etc/hotplug.d/firmware/11-ath11k-caldata $B/lib/upgrade/platform.sh $B/lib/preinit/09_mount_tp_data scripts/fit-dup-config.sh; do sh -n $f && echo "syntax ok: $f"; done
git add -A
git -c user.name="r5-port" -c user.email="r5-port@localhost" commit -q -m "qualcommax: ipq50xx: add support for TP-Link Archer Air R5 v1 (draft)"
git format-patch -1 -o $P/ >/dev/null && ls $P/*.patch
git show --stat HEAD | tail -12
