# TP-Link Archer Air R5 (EU) V1: Stock Firmware Analysis and OpenWrt Port Assessment

> **Scope:** offline/static analysis only. Nothing was flashed to the device, no commands were sent to it, and no extracted binary was executed.
> **Analysis date:** 2026-12-01. **Primary firmware:** 1.2.2 Build 20260528 rel.15418 (the version on your device). Comparison: 1.1.6 Build 20240508; 1.0.0/1.1.1/1.1.3/1.1.4 were checked at header level only.

## 0. Summary (TL;DR)

| Topic | Result |
|---|---|
| Firmware format | Every R5 release (1.0.0 → 1.2.2) uses the `fw-type:Cloud` format: RSA-2048 PSS signature + AES-128-CBC encryption (key/IV = PSS salt). There is **no** old, unencrypted "legacy" R5 firmware. |
| Decryption | Done with `tp-link-decrypt` (keys SHA256 `0a7857d4…6e64` ✔). Signature verification **succeeded** on all three images. |
| Content | Inner TP-Link partition table (`support-list`, `soft-version`) + **UBI** (`kernel` = FIT, `ubi_rootfs`). In 1.2.2 the rootfs moved from squashfs-xz to **UBIFS** with a vendor patch where compr type 3 = XZ. |
| Kernel / QSDK | **Linux 4.4.60**, 32-bit ARM (cortex-a7, musl 1.1.16), **QCA SPF 11.4** (`ilq-11-4_cs_qca`). Userland is OpenWrt "Attitude Adjustment 12.09-rc1" based. |
| Flash | **128 MB SPI-NAND** (QPIC), PEB 128 KiB, page 2 KiB. Dual slots: `rootfs` (0x640000) / `rootfs_1` (0x3040000), 42 MiB each, `tp_data` 0x5a40000. **Identical to AX55 v1.** |
| RAM | **256 MB** (DTB `MP_256`, CDT `…_512M16_DDR3_LM256.bin`, `tgt-mem-mode 2`). |
| Board | QCA reference **AP-MP03.3-C3** (default FIT config `config@mp03.3-c3`). The build config has `AX55_PRODUCT=y`, so R5's software is derived from the AX55 codebase. |
| Wi-Fi | IPQ5018 2.4 GHz (board_id 0x24) + **QCN6122/QCN6102** 5 GHz on **userpd2** (board_id 0x60), boot-args `PCIe0 / PD 2 / reset GPIO15`. |
| GPIO | Reset button GPIO25, WPS/"wifi" button GPIO31 (both active-low), LED: single bi-color, green `g_wan` GPIO22, orange `o_wan` GPIO11. GPIO17/GPIO38 = 5 GHz "chain" control lines. |
| Closest OpenWrt device | **TP-Link Archer AX55 v1** (flash/U-Boot/tp_data/GPIO) + **Mercusys MR80X v2** (256 MB, QCN6102 on pd2, memory-mode 2). |
| Biggest technical risk | On 256 MB IPQ5018 boards, OpenWrt main **ships Wi-Fi disabled** (ath11k memory/OOM). R5 is in the same class. |
| **Upgrade check** | All of it is in `nvrammanager`. RSA + AES + anti-rollback run **only for `fw-type:Cloud`**. **Any other fw-type → MD5 only (salt `7a2b15ed…`), no signature, no rollback check.** AX55's "Pr at 0x1C + md5-fix" trick is **still open** in 1.2.2 (verified independently; OpenWrt main uses the same path for Mercusys MR80X v2 with `mercusys-fwup.py`). |
| Install without UART | **Technically possible** via the stock web UI with a non-Cloud `factory.bin`. The hard part is the port itself (ethernet confirmation, Wi-Fi on 256 MB). Recovery: U-Boot web recovery accepts official firmware (AX55 analogy). Details in §9. |

---

## 1. Working environment and setup

Everything was done in **WSL2 Ubuntu-26.04**. (The WSL disk path was registered as `d:WSL`; it was corrected to `D:\WSL` and the old value was saved to `notes/wsl-registry-backup.txt`.)

| Folder | Contents |
|---|---|
| `firmware/` | The ZIP you downloaded (untouched) |
| `encrypted/` | Encrypted `.bin` files (v1.2.2, v1.1.6, `old/` 1.0.0–1.1.4) |
| `decrypted/` | `r5-v*.dec`, outputs of tp-link-decrypt |
| `extracted/v1.2.2`, `extracted/v1.1.6` | `kernel.itb`, `fit-list.txt`, `dtb/`, `dts/`, `bdf/`, `rootfs-selected/` |
| `~/r5work/` (inside WSL) | Fast-disk working copy; full rootfs trees live here (`extracted/v*/rootfs*`) |
| `scripts/` | All the scripts used, in run order (`NN-*.sh`, `*.py`) |
| `notes/` | Sub-reports and logs |
| `tools/` | `tp-link-decrypt`, `openwrt` (sparse), `openwrt-ax55-v1`, `tp-link-ax55-fw-hacks`, `keysrc-cache/` |

Running a script from Windows: `MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-26.04 -- bash /mnt/d/archer-r5-openwrt/scripts/<script>.sh`

### 1.1 Installing tools (`scripts/01-install-tools.sh`, as root)

```bash
# apt in WSL: IPv6 had no route and archive.ubuntu.com timed out, so:
echo 'Acquire::ForceIPv4 "true";' > /etc/apt/apt.conf.d/99force-ipv4
sed -i 's#http://\(archive\|security\).ubuntu.com/ubuntu/\?#http://mirrors.edge.kernel.org/ubuntu/#' /etc/apt/sources.list.d/ubuntu.sources   # scripts/02-switch-mirror.sh
apt-get install -y binwalk device-tree-compiler squashfs-tools xxd libssl-dev build-essential pipx \
  mtd-utils binutils-multiarch binutils-arm-linux-gnueabi binutils-aarch64-linux-gnu cargo rustc \
  liblzma-dev libbz2-dev zlib1g-dev libfontconfig1-dev u-boot-tools 7zip jq lz4 zstd
# as user:
cargo install --locked binwalk        # binwalk v3.1.0 → ~/.cargo/bin/binwalk   (scripts/04-binwalk3.sh)
pipx install ubi_reader && pipx inject ubi-reader zstandard
```

**ubi_reader patch (required for 1.2.2):** TP-Link's UBIFS uses compression type **3** for **XZ** (in mainline, 3 = ZSTD). Unpatched, ubi_reader writes ~70% of the files as all zeros. `scripts/patch_ubireader_xz.py` adds a small branch to `ubireader/ubifs/misc.py` (the original is kept as `misc.py.orig`): if the data has the XZ magic, it calls `lzma.decompress()`.

### 1.2 Keys and the decrypt tool (`scripts/03-extract-keys.sh`, `06-build-decrypt.sh`)

```bash
git clone https://github.com/robbins/tp-link-decrypt tools/tp-link-decrypt   # commit 7c45526
cd tools/tp-link-decrypt && git config core.autocrlf false && git rm -q --cached -r . && git reset -q --hard  # CRLF fix after a Windows clone
# The AX6000, Tapo C210 and rtk-maple GPL files were pre-downloaded to tools/keysrc-cache/;
# extract_keys.sh is run UNCHANGED, only `wget` is shimmed (tools/shim/wget) to copy from the cache.
echo yes | ./extract_keys.sh
#  → "Extracted RSA keys match the expected data."  (SHA256 0a7857d40fb02ff1b8d3cbce769e6c402a82a8094b4af553c54e4ffbdc4b6e64)
make                      # needs libssl-dev
./bin/tp-link-decrypt ~/r5work/encrypted/r5-v1.2.2.bin   # → "RSA-2048 … Firmware verification successful"
```

Note: tp-link-decrypt drops the last 0x14 bytes of the output file (it shrinks `fw_size` by `fw_data_pos` but writes from offset 0). In all three images that region is `0xff` padding, so no data is lost; it is still worth knowing when you compute offsets.

---

## 2. Firmware container structure

### 2.1 Outer ("Cloud") header (all versions)

| Offset | Size | Content (1.2.2 example) |
|---|---|---|
| 0x000 | 4 | Total file size, BE (`0x0254125b` = file size ✔) |
| 0x004 | 16 | MD5-like field (`fc2a155a…`). **Does not match** the classic tplink-safeloader salted MD5 (`7a2b15ed…` + file[0x14:]), nor the "signature zeroed / from 0x130 / from 0x230" variants (`scripts/check_md5.py`, `md5_variants.py`) → see §6 |
| 0x014 | 0xFC | `fw-type:Cloud\n` + zero padding |
| 0x110 | 4 | `0x00000200` → RSA-2048 (0x100 would be RSA-1024) |
| 0x114 | 20 | Magic `aa55 4c5e831f534ba1f8f7c918df8fbf7da1 55aa` |
| 0x130 | 256 | **RSA-2048 PSS-SHA256 signature.** Verified over file[0x14:] with this area zeroed |
| 0x130 → end | | **AES-128-CBC** encrypted payload. Key = PSS salt[0:16], IV = salt[16:32] (recovered from the signature with the public key). The real content starts at 0x230 |

Public key: the base64 blob `BgIAAAwkAABSU0ExAAgAAAEAAQCdocMd…` (MS PUBLICKEYBLOB, RSA_1, from AX6000's `nvrammanager`) verifies the R5 images, so R5 uses the same TP-Link "Cloud" key.

### 2.2 Inner structure after decryption

| Offset (1.2.2) | Content |
|---|---|
| 0x230 | 16 bytes (likely an MD5; it differs per version) |
| 0x250 | `0x00000100` + magic `aa55 9dd1a8c88331c969fbbfbcf0d43270c7 55aa` (inner header, "RSA-1024 / nosign" style) |
| 0x300 | 16 bytes (hash) |
| 0x320–0x1013 | `0xff` |
| 0x1014 | TP-Link fwup partition entry `support-list` → data at 0x1040, 0x19f bytes: `SupportList:` + 6 regions: special_id `55530000` (US), `45550000` (EU), `4A500000` (JP), `41550000` (AU), `43410000` (CA), `4B520000` (KR, new in 1.2.2). All `product_name:Archer Air R5,product_ver:1.0.0` |
| 0x11df | entry `soft-version` → `soft_ver:1.2.2 Build 20260528 rel.15418` / `fw_id:10972AA789B32331211AE9501C9E3086` |
| **0x125b** | **`UBI#`** UBI image (1.1.6: 0x1218), 0x2540000 bytes = 298 PEB × 128 KiB |

`scripts/parse_inner.py`, `scripts/08-inner-hdr.sh`, `scripts/09-ptn.sh`

### 2.3 UBI → FIT + rootfs

| | 1.2.2 | 1.1.6 |
|---|---|---|
| UBI geometry | PEB 131072, min I/O 2048 | same |
| Volume 0 `kernel` (static) | FIT, 2 096 424 B | FIT, 3 680 696 B |
| Volume 1 `ubi_rootfs` (dynamic) | **UBIFS** (default_compr=3 → vendor XZ), 2751 files | squashfs 4.0, xz, 256 KiB block, 2605 files |
| `rootfs_data` volume | not in the image (created on the device) | same |
| FIT default config | `config@mp03.3-c3` | `config@emulation-c2` (25 QCA reference DTBs) |
| DTBs in the FIT | `fdt@mp03.3`, `fdt@mp03.3-c2`, `fdt@mp03.3-c3` | 25 reference designs |
| Kernel | `ARM OpenWrt Linux-4.4.60`, lzma, load/entry 0x41208000, built `tplink@660d70ee502a` 2026-05-28 | `pan@ubuntu` 2023-10-16 |

```bash
# scripts/10-extract.sh, 11-dtb.sh, 24-patch-ubireader-xz.sh
off=$(grep -abo -m1 'UBI#' r5-v1.2.2.dec | cut -d: -f1); dd if=r5-v1.2.2.dec of=ubi.img bs=4M iflag=skip_bytes skip=$off
ubireader_display_info ubi.img
ubireader_extract_images -o vols ubi.img
dumpimage -l kernel.itb > fit-list.txt
dumpimage -T flat_dt -p 3 -o dtb/fdt@mp03.3-c3.dtb kernel.itb
dtc -I dtb -O dts -o dts/fdt@mp03.3-c3.dts dtb/fdt@mp03.3-c3.dtb
ubireader_extract_files -k -o rootfs-ubifs rootfs.sqsh            # 1.2.2 (UBIFS, with the patch)
unsquashfs -no-xattrs -d rootfs rootfs.sqsh                       # 1.1.6
~/.cargo/bin/binwalk r5-v1.2.2.dec                                # binwalk v3 scan
```

The bootloader (SBL/QSEE/U-Boot) is **not** in the update image; it only updates the `rootfs`/`rootfs_1` slots (see §6).

---

## 3. Flash type and partition table

**SPI-NAND, 128 MB** (`USE_NAND_FLASH=y`, `flash=128M`, DTS `qpic-nand@79b0000` `qcom,ebi2-nandc-bam-v2.1.1`, ECC 4-bit/512 B, bus width 8; there is also an `m25p80` node but it is a reference-design leftover). Source: `rootfs/etc/partition_config/partition-table` (plain text, copy at `extracted/v1.2.2/rootfs-selected/partition-table`):

| # | Name | Offset | Size | Note |
|---|---|---|---|---|
| 0 | 0:SBL1 | 0x000000 | 0x80000 | sbl1_nand.mbn |
| 1 | 0:MIBIB | 0x080000 | 0x80000 | QCA partition table |
| 2 | 0:BOOTCONFIG | 0x100000 | 0x40000 | |
| 3 | 0:BOOTCONFIG1 | 0x140000 | 0x40000 | |
| 4 | 0:QSEE | 0x180000 | 0x100000 | tz.mbn |
| 5 | 0:DEVCFG | 0x280000 | 0x40000 | |
| 6 | 0:CDT | 0x2c0000 | 0x40000 | **`cdt-AP-MP03.3_512M16_DDR3_LM256.bin`** → 256 MB DDR3 |
| 7 | 0:APPSBLENV | 0x300000 | 0x80000 | U-Boot env (`tp_boot_idx`) |
| 8 | 0:APPSBL | 0x380000 | 0x140000 | `openwrt-ipq5018-u-boot.mbn` |
| 9 | 0:ART | 0x4c0000 | 0x100000 | Wi-Fi calibration |
| 10 | 0:TRAINING | 0x5c0000 | 0x80000 | |
| 11 | **rootfs** | 0x640000 | 0x2a00000 (42 MiB) | OS slot 0 (`root.ubi`) |
| 12 | **rootfs_1** | 0x3040000 | 0x2a00000 (42 MiB) | OS slot 1 |
| 13 | tp_data | 0x5a40000 | 0x840000 | UBI: `default-mac`, `pin`, `device-id`, `product-info`, `certificate`, `radio`, `radio_bk`, `user-config`… (entries 14–33 are files inside tp_data) |

This table is **byte-for-byte the same** as AX55 v1's live `/proc/mtd` (FINDINGS.md in kuncy7/openwrt-ax55-v1). On AX55, `radio` (0x6280000, 0x440000) and `data` (0x66c0000, 0x80000) also show up as MTDs; on R5 the kernel takes its MTD list from MIBIB/SMEM, so whether those two areas exist needs a check on the device (`cat /proc/mtd`) or a MIBIB dump.

The upgrade-side details of the flash layout (fw_env.config, how slots are chosen, what nvrammanager writes) are in §6.

---

## 4. Hardware from the DTS (`extracted/v1.2.2/dts/fdt@mp03.3-c3.dts`)

### 4.1 General
- `model = "Qualcomm Technologies, Inc. IPQ5018/AP-MP03.3-C3"`, `compatible = "qcom,ipq5018-mp03.3-c3", "qcom,ipq5018"`, root property **`MP_256`**.
- `memory` node says 512 MB (`0x40000000 + 0x20000000`); U-Boot fixes it up at boot. The real RAM is 256 MB (ESMT M15T2G16128A, CDT `LM256`).
- `chosen`: `console=ttyMSM0,115200,n8`, `bootargs-append = " swiotlb=1"`; `serial0 = /soc/serial@78af000` (BLSP1 UART1, GPIO20/21 as on AX55).
- The differences between the FIT variants (mp03.3 / -c2 / -c3) are only a few `status = "disabled"` lines. The board is selected by U-Boot (machid / `config_name`).

### 4.2 Reserved memory (1.2.2)

| Region | Address | Size |
|---|---|---|
| nss | 0x40000000 | 8 MB |
| tzapp | 0x4a400000 | (dynamic) |
| smem | 0x4ab00000 | 1 MB |
| tz | 0x4ac00000 | 4 MB |
| q6_mem_regions | 0x4b000000 | **0x2a00000 (42 MB)** (was 0x3000000 in 1.1.6) |
| q6_code_data | 0x4b000000 | 256 KB |
| q6_ipq5018_data | 0x4c000000 | 11 MB |
| m3_dump / q6_etr_dump | 0x4cb00000 | 1 MB / 896 KB |
| q6_qcn6122_data1 | 0x4cc00000 | 13 MB |
| m3_dump_qcn6122_1 / etr | 0x4d900000 | 1 MB |
| bt | 0x07000000 | 352 KB |

On 256 MB, the Wi-Fi firmware alone takes ~42 MB, plus NSS 8 MB and TZ/SMEM ~5 MB → that's why OpenWrt is a problem on 256 MB boards (§7.3).

### 4.3 Ethernet

| Node | Contents |
|---|---|
| `dp1` (gmac0) | `qcom,nss-dp`, id 1, `qcom,phy-mdio-addr = <7>`, `mdio-bus` = mdio0, `phy-mode "sgmii"`, link-poll → **the IPQ5018's internal GE PHY** (mdio0 addr 7) |
| `dp2` (gmac1) | `qcom,nss-dp`, id 2, `phy-mode "sgmii"`; in ess-switch `port@1 forced-speed 2500` → uniphy0 → external chip |
| `mdio@88000` (mdio0) | ethernet-phy reg 7 (internal GE PHY) |
| `mdio@90000` (mdio1) | phy 0–3, `phy-reset-gpio` **GPIO33** |
| `ess-switch@0x39c00000` | `qcom,ess-switch-ipq50xx`, `switch_mac_mode = 0x0c` (SGMII channel0), `cmnblk_clk internal_96MHz`, port1 = GE PHY@7, port2 = forced 2500 |
| `ess-switch1@1` | `qcom,ess-switch-qca83xx`, MDIO, `reset_gpio = <39>`, `switch_cpu_bmp 0x40`, `switch_lan_bmp 0x1e`, `switch_wan_bmp 0x00` |

**Note:** this ethernet block is **identical** to the OEM DTS kuncy7 documented on AX55 (reset 39 / lan_bmp 0x1e / wan_bmp 0 / mac_mode 0x0c / "qca83xx" label). On AX55 that template was in fact driving an RTL8367S, and the real reset was GPIO33. So the DTS was not adapted for R5; the **real port topology cannot be determined from the DTS**.

Evidence from the rootfs:
- The kernel has no PHY/switch driver; everything goes through `qca-ssdk.ko` + `qca-nss-dp.ko`. The SSDK contains both **RTL8367S/RTL8367D** (`/proc/driver/rtl8367s`, `find rtk switch`, `rtl8367_gpio_reset`) and **RTL8221B** (2.5G PHY, `rtl8221b and go init flow`) drivers. Since this module is shared across the AX55 family, its presence is not proof.
- The `lib/switch/core_phy.sh` and `etc/hotplug.d/iface/08-switch_lut` scripts write to `/proc/driver/rtl8367s/*`, but they are AX55-common (`AX55_PRODUCT=y`) and have no R5-specific branch.
- `etc/config/switch` / `network` / `qca-ssdk` contain QCA template values (`eth0`/`eth1`, IPQ806X comments).
- The product `profile` (`etc/partition_config/profile`) can't be opened with the classic DES key, but it **is** opened with the AES-256-CBC config key (§8). In the decrypted `profile.xml` / `default-config.xml`: `small_mem=yes`, **`wan_ifname=eth1.4094`**, `lan_port=4`, IPTV `wan=eth1.4094`, `lanport="1 2 3 4"` (same in 1.1.6).

**Most likely topology:**
- **(B) — most likely:** WAN comes from a switch port through **gmac1 (eth1) on VLAN 4094**. This is exactly the AX55 RTL8367S model (gmac1 → uniphy0 → HSGMII/SGMII → RTL8367S; WAN = a switch port). On R5, only 2 of the switch's 5 ports would be wired out; `lan_port=4` is probably an AX55 leftover. Confidence: **medium**.
- (A) — less likely: gmac0 + internal GE PHY + an external 1G PHY. If that were the case, the stock WAN would be expected on `eth0`, not `eth1.4094`.

**How to confirm:** the chip next to the ethernet jacks in the FCC internal photos (RTL8367S = QFN-88), or `dmesg`/`/proc/driver/rtl8367s` from a stock root shell (§9.4 step 2).

**How to settle it:** without opening the device, identify the chip next to the ethernet jacks in the FCC internal photos: RTL8367S (QFN-88, 5-port switch), RTL8211F/RTL8221B (PHY), QCA8081, or none at all.

### 4.4 GPIO

| Function | GPIO | Polarity | DTS node / evidence | AX55 v1 (OpenWrt) |
|---|---|---|---|---|
| Reset button | **25** | active-low, KEY_RESTART (0x198) | `gpio-keys-polled/reset` | 25 ✔ same |
| WPS / "wifi" button | **31** | active-low, KEY_WLAN (0xee) | `gpio-keys-polled/wifi` | 31 ✔ same (KEY_RFKILL in OpenWrt) |
| LED green (`g_wan`) | **22** | active-high, default keep | `leds/g_wan`; `ledctrl` → `/sys/class/leds/g_wan` | AX55: 22 = **orange** WAN |
| LED orange (`o_wan`) | **11** | active-high, default keep | `leds/o_wan` | AX55: 11 = **green** WAN |
| `chain0_5g` | 17 | active-high, default off → **driven low** | `leds/chain0_5g` | – |
| `chain1_5g` | 38 | 1.2.2: active-low/off, 1.1.6: active-high/on → **driven high in both** | `leds/chain1_5g` | AX55: USB LED |
| mdio1 PHY/switch reset | 33 | – | `mdio@90000 phy-reset-gpio` | 33 = RTL8367S reset |
| "qca83xx" reset_gpio | 39 | – | `ess-switch1` (template) | bogus on AX55 |
| QCN6122 reset / PCIe PERST | 15 | active-low | `boot-args …0x0f`, `perst-gpio` | – |
| UART | 20/21 | – | `blsp0_uart0` | same |

The single front LED is **bi-color (green + orange)**. On R5 the software uses it as the "WAN0/WAN1 LED" (`ledcli WAN0_ON/OFF`, `WAN1_*`) → green = online, orange = no internet. The AX55 port has the 11/22 colors the other way round. Since the OEM labels on R5 might also be wrong, the colors need a check on the device.

The `chain*_5g` lines are most likely the 5 GHz FEM/antenna-chain enable lines. In OpenWrt they should be fixed as `gpio-hog`s (GPIO17 output-low, GPIO38 output-high), not as LEDs. Their function is unverified.

### 4.5 Wi-Fi

| | IPQ5018 (2.4 GHz) | QCN6122/QCN6102 (5 GHz) |
|---|---|---|
| DTS node | `wifi@c000000` `qcom,cnss-qca5018` | `wifi1@c000000` `qcom,cnss-qcn6122` (`wifi2` disabled) |
| board_id | **0x24** | **0x60** |
| userpd | `q6v5_wcss_userpd1` | **`q6v5_wcss_userpd2`** |
| bdf-addr (OEM) | 0x4c000000 | 0x4d200000 / 0x4cc00000 |
| caldb | 0x4d000000, 2 MB | 0x4e400000, 5 MB |
| tgt-mem-mode | **2** (256 MB profile) | 2 |
| q6 boot-args | – | `<0x1 0x4 0x2 0xf 0 0>` = PCIe0, PD id 2, reset GPIO15 |
| BDF files | `lib/firmware/IPQ5018/WIFI_FW/bdwlan.b24` | `…/qcn6122/bdwlan.b60` |

Region-specific BDFs exist (`/EU/default/…`, `/US/…`, `/KR/…`, `/AU/…`, `/CA/…`, `/JP/…`). The EU and default copies were placed under `extracted/v1.2.2/bdf/` (md5: EU b24 `4b77efc9…`, b60 `a0c49da5…`). For OpenWrt, `board-2.bin` (`ipq-wifi-tplink_archer-air-r5`) is built from these. Calibration is in `0:ART` (on AX55, IPQ5018 is at ART+0x1000 and QCN6122 at ART+0x26800; the same offsets are likely on R5).

---

## 5. Kernel and QSDK version

- `Linux version 4.4.60 (tplink@660d70ee502a) (gcc version 5.2.0 (OpenWrt GCC 5.2.0 fc298e3+r49254)) #1 SMP PREEMPT Thu May 28 03:38:16 UTC 2026` (1.2.2); 1.1.6: `pan@ubuntu … Mon Oct 16 19:57:45 CST 2023`.
- Build path: `…/Archer_AirR5_v1.0__Job_5__Secure_Release__Part_2_Tag_Release/QCASPF11_4/ilq-11-4_cs_qca/build_dir/target-arm_cortex-a7_musl-1.1.16_eabi` → **QCA SPF 11.4 (QSDK 11.4 CS)**, 32-bit ARMv7 userland (even though the SoC is aarch64).
- `/etc/openwrt_release`: `OpenWrt Attitude Adjustment 12.09-rc1`, `DISTRIB_TARGET="board_ipq50xx/generic"`.
- `iplatform.config` highlights: `AX55_PRODUCT=y`, `USE_NAND_FLASH=y`, `NM_FLASH_SIZE=0x3700000`, `LEDCTRL_BOARD_TYPE="board_air_r5"`, `SWITCH_LED_BOARD_TYPE="BOARD_AIR_R5"`, `PRODUCT_FILE_BORAD_TYPE="board_ipq50xx_uniform"`, `DROPBEAR_VERSION="2019.78"`, `SUPPORT_SSH_DISABLE_DEFAULT=y`, `BUSYBOX_CONFIG_TELNETD=y`.
- `product-info`: `product_id:30001005`, `hw_ver:00000001`, `hw_id:637BC65B4D15818520D6617537EB67D3`, `oem_id:1864A025072EC5EBD19E1891D67A85C8`.

```bash
strings Image | grep -m1 "Linux version"                                  # scripts/11-dtb.sh
strings -a rootfs-ubifs/lib/modules/4.4.60/wifi_3_0.ko | grep -m1 QCASPF   # scripts/37-qsdk.sh
grep -iE "ETH|SWITCH|LED|NAND|AX55|SSH|TELNET" rootfs-ubifs/etc/iplatform.config  # scripts/26-hw2.sh
```

---

## 6. Upgrade mechanism and signature check

Detailed report: `notes/upgrade-findings.md` (disassembly: `notes/A-work/nvram122-keyfuncs.dis.txt`, scripts `scripts/A-01…A-27`). The key findings were **verified independently** (`scripts/41-verify-md5path.sh`, `42-verify-dispatch.sh`).

### 6.1 Flow
```
web UI (LuCI, firmware.lua, bytecode) → /tmp/firmware.bin
  → fmup.upd_fm() → nvrammanager -c /tmp/firmware.bin      (all checks happen here)
  → /sbin/sysupgrade (image check always passes) → nvrammanager -u
      → nm_upgradeUbiImg: ubiformat /dev/mtd<inactive slot> -y -f <file> -o <ubi_off> -S <len> -F /tmp/ubiflag
      → fw_setenv tp_boot_idx <new slot>
cloud/auto-upgrade: cloud_upgrade, dut_auto_upgrade → /tmp/cloud_up.bin → same nvrammanager path
```
- `nvrammanager` (`/usr/bin`, ARMv7, musl, does not use libcrypto) is the **only** component that verifies the image and writes flash. tddp has no upgrade command. `wlanfw-upgrade.sh` only rebuilds local Wi-Fi firmware.
- `sysupgrade.conf`, `fw_printenv/fw_setenv` exist. `/etc/fw_env.config` is generated at first boot (`uci-defaults/30_uboot-envtools`); expected `/dev/mtdN 0x0 0x40000 0x20000 0x2` (on AX55 N=7).
- Slot selection: if `/proc/cmdline` contains `ubi.mtd=rootfs_1` the inactive slot is `rootfs`, otherwise `rootfs_1`. The new image always goes to the **inactive** slot, so stock stays in the other one.

### 6.2 Where is the signature checked?
`nvrammanager` reads the `fw-type:` value with `sscanf(file+0x14, "fw-type:%255[^\"\t\r\n]")` and walks the table at `.data` 0x468b4:

```
.data 0x468b4: 24530300 02000000 3cf10100 | 00000000 00000000 00000000   → {"Cloud", flag=2, handle_fw_cloud@0x1f13c}, NULL
0x1f86c: mov r0,#1 ; bl set_flag          ← no match: flag = 1
0x1f88c: bl strcmp ... bl set_flag(entry.flag)   ← "Cloud": flag = 2
0x1f8cc: get_flag()==1 ? → copy salt at .data 0x468d0 (7a2b15ed9b98596de504ab44ac2a9f4e) into [0x04:0x14], md5(file+4, len-4) compare
                     : → blx handler (handle_fw_cloud: RSA-2048 PSS-SHA256 + AES-128-CBC decrypt inside the PSS verifier)
```

| fw-type | Check | Decryption | Anti-rollback |
|---|---|---|---|
| `Cloud` | RSA-2048 PSS (key = base64 `BgIAAAwk…` at 0x469ac). RSA-1024 PKCS#1 fallback at 0x468e0, refused only for SG | AES-128-CBC (key/IV = PSS salt) | **Yes** (`nm_checkSoftVer`) |
| **anything else** (e.g. `Proud`, empty, no `fw-type:` line) | **MD5 only**: `MD5(salt ‖ file[0x14:])` == `file[0x04:0x14]` | **None** (payload must be plaintext) | **No** (skipped when flag ≠ 2) |

Then, in every case: `support-list` must contain the device's `product_name/product_ver/special_id` (EU: `{product_name:Archer Air R5,product_ver:1.0.0,special_id:45550000}`), `soft-version` must parse as `soft_ver:%d.%d.%d`, total size must be in `(0x1813, 0x3701814]`, and the UBI must fit in a 42 MiB slot.

The 0x04 MD5 field in genuine Cloud images is **never checked** (that's why it didn't match in §2.1; ~400 variants were tried).

### 6.3 "MD5 path still open?" (lmadarassy/tp-link-ax55-fw-hacks comparison)

| AX55 hack step | R5 1.2.2 equivalent | Status |
|---|---|---|
| `01-unpack.sh`: header up to `UBI#` + UBI split | Possible after decryption: header = `dec[0:0x125b]` | ✔ |
| Rebuild the UBI (`kernel` + `ubi_rootfs` + `rootfs_data`) | R5 stock: `kernel` (FIT) + `ubi_rootfs` (UBIFS-XZ); `rootfs_data` is created at runtime | ✔ (same volume names) |
| Write `Pr` at 0x1C (`Cloud` → `Proud`) | Same offset (0x14 + strlen("fw-type:") = 0x1C), same table lookup | ✔ **open** |
| `md5-fix`: BE size at 0x00, `MD5(salt ‖ file[0x14:])` at 0x04 | Same salt, same range | ✔ **open** |
| Downgrade protection | Skipped for non-Cloud images | ✔ bypassed |
| The image is decrypted/plaintext | The MD5 path doesn't decrypt → **plaintext** payload required | ✔ (start from the `.dec` file) |

**Verdict: OPEN** (static analysis; high confidence on the `nvrammanager` logic). **Independent corroboration:** OpenWrt main's `scripts/mercusys-fwup.py` (Mercusys MR80X v2 `factory.bin`) uses the same fallback ("only "Cloud" maps to RSA-2048; any other value falls back to an MD5-only integrity check"), with the same salt and the same `MAX_LEN = 0x3701814`. So this path already ships in OpenWrt as an install method for a sibling device in the same family.

**Not verified:** (1) the web UI Lua (`firmware.lua`, bytecode) may have an additional extension/size check before `nvrammanager` (only strings were read); (2) whether TP-Link's ubiformat/U-Boot accepts the UBI geometry an OpenWrt image produces (on AX55 OpenWrt's `factory.ubi` boots from the same U-Boot); (3) the R5 U-Boot secure-boot fuse state.

### 6.4 Anti-rollback
`nm_buildUpgradeStruct` (0x13c1c) → `nm_checkSoftVer` (0x138a8) runs **only when flag == 2 (Cloud)**. Outside SG it compares major.minor (1.2.x → 1.1.x is refused); in SG it compares all three components. If `popen("getfirm COUNTRY")` fails it **fails open**. There's no fuse, U-Boot variable or min-version flag; `fw_id` isn't used. This is the "This firmware cannot be downgraded" note in the release notes: a purely software check.

### 6.5 Other notes
- If `/tmp/firmware_checked` exists, the PSS verifier skips the hash compare (`fwv2_upgrade_timer` deletes it after 30 minutes). Exploiting this needs local write access; it isn't reachable remotely.
- In 1.2.2, writes to the identity partitions (`default-mac`, `device-id`, etc.) are blocked outside factory mode.

### 6.6 U-Boot hints
- U-Boot is **not** in the update image (`APPSBL` = `openwrt-ipq5018-u-boot.mbn`, only in the factory flash). The rootfs has no TFTP/recovery strings; preinit failsafe is OpenWrt's default 192.168.1.1 (and the wait hook is commented out, see §8).
- By AX55 analogy (GPL `cmd_bootqca.c` / `nm_fwup.c`, kuncy7 FINDINGS): boot slot `tp_boot_idx`; if the selected slot's FIT can't be loaded it tries the other slot, and if both fail it opens **httpd recovery**: hold **Reset** at power-on → PC `192.168.0.10/24` → `http://192.168.0.1`. This recovery is **RSA-gated** (`handle_fw_cloud`) and accepts only genuine TP-Link `.bin` files. That makes it a reliable safety net for going back to stock, but OpenWrt can't be installed through it. **There's no boot counter**: a kernel that loads but then hangs doesn't trigger a fallback.
- No evidence of TFTP recovery (no IP/file name was found). Whether this applies to R5 should be checked against TP-Link's R5 GPL code (U-Boot source) — not done here.

---

## 7. OpenWrt comparison (`qualcommax/ipq50xx`, main @ `83fbea0d`, 2026-12-01)

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/openwrt/openwrt.git tools/openwrt
git -C tools/openwrt sparse-checkout set target/linux/qualcommax package/firmware/ipq-wifi scripts
# 29 ipq5018 DTS files were summarized for ethernet/Wi-Fi/flash/memory-mode (commands in the conversation log, outputs in §7.1)
```

### 7.1 Candidates

| Device (OpenWrt) | Similarity | Difference |
|---|---|---|
| **TP-Link Archer AX55 v1** (`ipq5018-archer-ax55-v1.dts`, PR #24197) | **Closest.** Same NAND partition table (byte for byte), same U-Boot dual-slot (`tp_boot_idx`), `tp_data` (`default-mac`), `0:ART` caldata, buttons GPIO25/31, UART, QCN6122, RTL8367S on gmac1→uniphy0→HSGMII (R5 stock profile: `wan_ifname=eth1.4094`, same model), mdio0 must stay on, `config@mp03.3` family, software built with `AX55_PRODUCT=y` | AX55: **512 MB**, QCN6122 on **pd3** (no boot-args), 5 switch ports, USB 3.0, 7 LEDs |
| **Mercusys MR80X v2** (`ipq5018-mr80x-v2.dts`) | TP-Link family; 128 MB NAND; RTL8367S DSA; **256 MB-class**, QCN6102 on **pd2**, `ath11k-fw-memory-mode = <2>`, `bdf-addr 0x4c400000 / 0x4d100000`, `m3-dump 0x4df00000`; **`factory.bin` = `mercusys-fwup` (MD5 path, installable from the stock web UI)** | **Wi-Fi disabled** in the DTS (OOM); boot-args PCIe1/GPIO27 (R5: PCIe0/GPIO15); `KERNEL_IN_UBI`, `config@mp02.1` |
| Linksys MX2000 / MX5500 | ipq5018 + qcn6122 pd2 + qca8337 | Different vendor (Linksys U-Boot/partitions), QCA switch |
| GL.iNet GL-X2000 / B3000 | 2-port GL-X2000 (gmac0 + gmac1/AR8031) | GL U-Boot, different flash layout |

**Conclusion:** base the R5 port on **AX55 v1** (DTS/flash/U-Boot/base-files/sysupgrade), and take the **Wi-Fi memory settings and factory image** from **MR80X v2**.

### 7.2 What needs to change for the port (`ipq5018-archer-air-r5-v1.dts` from AX55)

| Area | Change | Confidence |
|---|---|---|
| model/compatible | `"TP-Link Archer Air R5 v1"`, `"tplink,archer-air-r5-v1", "qcom,ipq5018"` | – |
| NAND partitions | Copy from AX55 as-is (0:SBL1 … tp_data). Verify the `radio` (0x6280000) and `data` (0x66c0000) areas on R5 from `/proc/mtd` | high / medium |
| Ethernet | Keep the AX55 block (gmac1 2500base-x fixed-link → uniphy0 → `realtek,rtl8365mb` @mdio1 addr 29, reset GPIO33). Find out **which 2** of the 5 switch ports are wired and give only those labels (`wan`, `lan`). Watch out for the RTL8367S-VB ("family D", id 0x6642) risk, as on AX55 | medium (profile `eth1.4094`); needs FCC photo / boot log |
| USB | **Remove** (R5 has no USB host; USB-C is power only): `usbphy*`, `usb`, `reg_usb_vbus`, `led-usb` | high |
| LEDs | One bi-color LED: green GPIO22 + orange GPIO11 (OEM names `g_wan`/`o_wan`; AX55 has them the other way round, needs testing). `led-boot/running = green`, `led-failsafe/upgrade = orange` | medium |
| 5G chain GPIOs | `gpio-hog`: GPIO17 output-low, GPIO38 output-high (the OEM drives them as `chain0_5g`/`chain1_5g` "leds") | medium |
| Buttons | Same as AX55: reset GPIO25, WPS GPIO31 (`KEY_WPS_BUTTON` or `KEY_RFKILL`) | high |
| Wi-Fi 5 GHz | `&wifi1 { qcom,rproc = <&q6_wcss_pd2>; qcom,userpd-subsys-name = "q6v5_wcss_userpd2"; … }`, `&q6v5_wcss { boot-args = <0x1 0x4 0x2 0xf 0x0 0x0>; }` (PCIe0, PD2, reset GPIO15) | high (from the OEM DTS) |
| ath11k memory | `qcom,ath11k-fw-memory-mode = <2>` (256 MB, OEM `tgt-mem-mode 2`), bdf/m3 addresses as on MR80X v2 | medium |
| Calibration | `11-ath11k-caldata`: like AX55, `0:ART` 0x1000 (IPQ5018) / 0x26800 (QCN6122), MAC = `tp_data/default-mac` (+offsets to be determined) | medium |
| BDF | New `ipq-wifi-tplink_archer-air-r5-v1` package: `bdwlan.b24` + `qcn6122/bdwlan.b60` (EU) → `board-2.bin`, `calibration-variant = "TP-Link-Archer-Air-R5-v1"` | high |
| base-files | Add R5 to AX55's `09_mount_tp_data`, `02_network` (2 ports), `01_leds`, `11-ath11k-caldata`, `platform.sh` (dual-slot `tp_boot_idx` sysupgrade) entries | high |
| Image recipe | `Device/tplink_archer-air-r5-v1`: `FitImageLzma`, `UbiFit`, `DEVICE_DTS_CONFIG := config@mp03.3-c3`, `BLOCKSIZE 128k`, `PAGESIZE 2048`, `IMAGE_SIZE 43008k`, `NAND_SIZE 128m`, `kmod-dsa-rtl8365mb`, `ath11k-firmware-ipq5018-qcn6122`. **Plus** `IMAGES += factory.bin` with `IMAGE/factory.bin := append-ubi \| check-size \| mercusys-fwup <non-Cloud fw-type>` and `SUPPORT_STRING := SupportList:\n{product_name:Archer Air R5,product_ver:1.0.0,special_id:45550000}\n…` | high (the tooling already exists) |

### 7.3 The biggest technical risk: 256 MB RAM and Wi-Fi
In OpenWrt main, **every** 256 MB IPQ5018 + QCN6102 board ships with Wi-Fi **disabled**:
- `ipq5018-mr80x-v2.dts`: "ath11k Wi-Fi consumes too large memory spaces … To prevent OOM … disable Wi-Fi"
- `ipq5018-rax3000q.dts`: "256M RAM is too small for ath11k, so WiFi is disabled to prevent OOM."
- `ipq5018-wrc-x3000gs2.dts`: same.

R5 is in the same class (`MP_256`, `small_mem=yes`). Stock gets by with ~42 MB of reserved Q6 memory plus NSS offload; in OpenWrt, the ath11k host driver + reserved areas leave very little room for userspace. **Realistic expectation:** for the first port, ethernet + LuCI work; Wi-Fi would ship disabled by default or be usable only with care (memory-mode 2, a small `q6_region`, no LuCI/extra packages). For an "Air" product whose main purpose is Wi-Fi, this is the biggest open problem. Watch the forum threads (MR80X v2 / RAX3000Q) for ath11k memory optimizations.

---

## 8. Debug access clues (listed only, nothing tried)

| Component | Status (1.2.2) | Evidence |
|---|---|---|
| **telnetd** | Binary exists (`BUSYBOX_CONFIG_TELNETD=y`), init script `telnet` has **no START**, so it never starts by itself | `etc/init.d/telnet` |
| **dropbear 2019.78** | Listens on TCP **20001**; only TP-Link `admin`/cloud authentication, no Linux-account login. In 1.2.2 port 20001 is rejected by default in all regions and opened per client | `etc/init.d/dropbear`, firewall, `SUPPORT_SSH_DISABLE_DEFAULT=y` |
| Accounts | `root` and `admin` have no hash (`x`), admin's shell is `/bin/false` | `etc/passwd`, `etc/shadow` |
| diag_socket_app, ftm, cnss_diag | Start only when Wi-Fi is **uncalibrated** (`is_cal`) | init.d |
| Failsafe | `login.sh` is passwordless, but the preinit wait hook is commented out, so it's unreachable | `lib/preinit` |
| Config backup/restore | AES-256-CBC + zlib container | stock Lua/binaries |

Possible weaknesses found in other stock services during this review are
**intentionally not published** here. None of them is needed for an OpenWrt
install: the MD5 upgrade path in §6.3 writes the image directly. The product
profile has `small_mem=yes`, `wan_ifname=eth1.4094` and `lan_port=4`
(see §4.3 / §7).

---

## 9. Can it be installed without UART? Realistic assessment

### 9.1 How similar devices were installed
Detail: `notes/similar-devices-install.md` (commit messages and URLs).

| Device | Status | Install | UART? |
|---|---|---|---|
| Archer AX58 v2 | **Not in main**, downstream kuncy7/openwrt-nss-edma `8f763c94` (PR #42); 256 MB, same board as AX55 | "As on AX55": repack an old unencrypted stock image with telnet enabled, then `mtd write` to the inactive slot. The porter tested via TFTP initramfs | No (needs an old unencrypted firmware) |
| Archer AX53 v2 | Not in main, same tree `7c5a3423` (PR #44), same board as AX58 v2 | No install section in the commit; the porter used U-Boot TFTP | Yes (as documented) |
| EX511 v2 | Not in main, gusfm/openwrt-nss-edma `028b9c8f9b49` | Ctrl-C in U-Boot → `tftpboot` initramfs → `sysupgrade -n`. No stock image exists; back to stock only via a NAND backup | **Yes** |
| Archer AX55 v1 | **In main** (PR #24197) | Old unencrypted stock + `fw-type` "Pr" + md5-fix → telnet root → `mtd write factory.ubi` → `fw_setenv tp_boot_idx` | No |
| **Mercusys MR80X v2** | **In main** (PR #24919, `938f67a519de`) | **OpenWrt `factory.bin` (`scripts/mercusys-fwup.py`, non-"Cloud" fw-type + salted MD5) is uploaded directly from the stock web UI → Local Update.** No shell needed | **No** |

### 9.2 What this means for R5
- **The AX55 path as-is doesn't work:** R5 has no old unencrypted firmware (§2), and 1.2.2 → 1.1.x is blocked by the Cloud-path anti-rollback.
- **But the underlying mechanism is still there:** R5 1.2.2's `nvrammanager` uses the **MD5-only branch with no RSA, no decryption and no anti-rollback** for any `fw-type` other than "Cloud" (§6.2–6.3, verified independently). This is the same path MR80X v2 uses in OpenWrt main.
- **So a no-UART install via the web UI is technically possible** — with these conditions:
  1. An R5 port has to exist first (DTS/base-files/image recipe from §7.2). The ethernet port mapping can't be finalized without a test on the device; that needs root on stock (§9.4 step 2) or trial and error.
  2. The web UI Lua (`firmware.lua`, bytecode) must not reject non-Cloud images before `nvrammanager` (unverified; on MR80X it passes with the same architecture).
  3. The R5 U-Boot secure-boot fuse must **not** be blown (unverified; on all siblings it isn't, and unsigned FITs boot).

### 9.3 Risks

| Risk | Impact | Mitigation |
|---|---|---|
| The OpenWrt kernel loads but hangs (wrong DTS, ethernet/NAND bug) | U-Boot has **no boot counter**, so it won't go back to stock. Without UART you can't see why | U-Boot web recovery (hold Reset at power-on → 192.168.0.1, PC 192.168.0.10). It's RSA-gated, but accepts **official TP-Link firmware**, so you can return to stock. *R5 having this recovery is an AX55 analogy; confirm it from the R5 GPL U-Boot source* |
| FIT fails to load / wrong `config@` | U-Boot tries the other slot (stock); `rootfs-backup` then copies stock over the OpenWrt slot | Self-healing; nothing needed |
| RTL8367S "family D" (id 0x6642) or a different switch/PHY | Ethernet dead; Wi-Fi is off by default too → **no network access at all** | Make sure the DTS has a fallback. Check the chip id beforehand from a stock root shell (`dmesg`/`/proc/driver/rtl8367s`) |
| 256 MB RAM, ath11k OOM | Wi-Fi disabled or unstable | MR80X v2 approach: memory-mode 2, a small q6 region, a minimal package set |
| Losing `0:ART` / `tp_data` | Wi-Fi calibration/MAC gone for good | Don't write to those areas; take a backup from a stock root shell before installing |
| The Lua layer rejects non-Cloud images | The MD5 path can't be reached from the web UI | Alternative: a root shell (§8) → `mtd write` to the inactive slot + `fw_setenv tp_boot_idx` |
| Unknown 1.2.2 UBIFS-XZ kernel patch | A repacked stock rootfs might not mount with standard compression | When repacking stock, use the same vendor format or a 1.1.6-style squashfs layout |

### 9.4 Recommended first step (lowest risk → highest)

**Step 0 — fully offline, zero risk:**
- Get TP-Link's **Archer Air R5 GPL code** and check the U-Boot source (`cmd_bootqca.c`, `nm_fwup.c`) for: httpd recovery (IP/button), slot fallback, `QFPROM_IS_AUTHENTICATE` handling.
- Identify the chip next to the ethernet jacks in the **FCC internal photos** (RTL8367S? another Realtek PHY?).

**Step 1 — the safest live test of the path (later, when you decide):** make a "Proud" (non-Cloud) + `md5-fix` repack of the **stock 1.2.2 decrypted image without changing anything else** and upload it from the web UI. If it's accepted, the same stock 1.2.2 gets written to the other slot and boots. If it's rejected, nothing changes. This shows that the Lua + `nvrammanager` + slot-switch chain works for non-Cloud images **without changing the device**. Building it (offline):
```bash
# Generate it with the OpenWrt tool (the UBI part comes from stock 1.2.2):
dd if=decrypted/r5-v1.2.2.dec of=stock-ubi.img bs=4M iflag=skip_bytes skip=$((0x125b))   # +0x14 ff padding is not needed
python3 tools/openwrt/scripts/mercusys-fwup.py stock-ubi.img -o r5-stock-proud.bin \
  --fw-type Proud --soft-ver "9.9.9 Build 20260528 rel.15418" \
  --support 'SupportList:\n{product_name:Archer Air R5,product_ver:1.0.0,special_id:45550000}\n'
# Alternative (AX55 method): dec[0:0x125b] + UBI, write "Pr" at 0x1C, tools/tp-link-ax55-fw-hacks/src/md5-fix
```
*(This file was NOT created or tried as part of this analysis.)*

**Step 2 — root shell on stock (optional but strongly recommended for the port):** add `telnetd -l /bin/sh &` to `/etc/rc.local` in the stock rootfs, repack with the same method, and upload. From there: `cat /proc/mtd`, `cat /proc/cmdline`, `fw_printenv`, `dmesg | grep -i rtl`, backups of `0:ART`/`tp_data`/`0:APPSBL`/`0:MIBIB`. This settles every unknown in §4.3 and §7.2.

**Step 3 — OpenWrt:** build `factory.bin` with the §7.2 port (`mercusys-fwup` + R5 support-list) → web UI, or from the step 2 shell: `mtd write factory.ubi <inactive slot>` + `fw_setenv tp_boot_idx`. Stock stays in the other slot.

### 9.5 Bottom line
- **UART is not technically required:** R5 1.2.2 still has the non-RSA MD5 upgrade path, and OpenWrt main already uses the same mechanism for a sibling device. The "no downgrade" restriction doesn't apply to this path either.
- **What makes it hard isn't the install but the port itself:** the ethernet topology still has to be confirmed, and 256 MB RAM limits Wi-Fi. Developing the first port without a serial console is blind; a root shell from step 2 removes most of that blindness.
- **Confidence:** that `nvrammanager` accepts a non-Cloud image is **high** (verified in the code + the MR80X precedent). That the whole chain works from the web UI is **medium-high**. That a usable OpenWrt with Wi-Fi comes out of it is **low-medium** (because of the RAM).

---

## 9.6 Update (second round): FCC photo, GPL U-Boot, test images, port draft

- **FCC photo:** the switch is **RTL8367S** → the ethernet model is the same as AX55 (the "family D"/VB variant can't be ruled out from the marking).
- **GPL U-Boot** (`GPL_air_r5.tar.gz`, `qca/src/u-boot-2016`, scripts `52…62`, `74`, `75`):
  - Recovery: **Reset (GPIO25) held at power-on** or both slots corrupted → httpd `192.168.0.1` + **DHCP server**. `nm_upgradeFirmware()` → **always RSA** (`handle_fw_cloud`), no MD5 fallback → accepts only official images (a reliable path back to stock).
  - Boot: `tp_boot_idx` → on failure, the other slot → if both fail, httpd. Secure boot depends on `QFPROM_IS_AUTHENTICATE`.
  - FIT config: the `config_name` env var takes priority; otherwise U-Boot's own DTB (by machid) is used: `config@mp03.3` (0x8040002) / `-c2` / `-c3` (0x8040202). **If it isn't found, `do_boot` fails → the other slot (stock) boots** (harmless). Which name R5 uses is **unknown** (CDT name "AP-MP03.3", but the stock FIT default is c3). Check: `cat /proc/device-tree/model` from the step 2 shell; alternative: `fw_setenv config_name config@mp03.3-c3`.
- **Test images (not flashed, offline-validated, `images/`):**
  - `step1-r5-stock122-proud.bin` (sha256 `558f819d…`): stock 1.2.2 UBI unchanged, only the container is non-Cloud + salted MD5.
  - `step2-r5-stock116-telnet.bin` (sha256 `d200ee89…`): stock 1.1.6 kernel+squashfs plus `telnetd -l /bin/sh` in `rc.local` (passwordless root on LAN, temporary; going back = official 1.2.2). The 1.2.2 kernel only supports TP-Link's custom UBIFS-XZ, which is why 1.1.6 is used.
  - Validator: `scripts/r5fwup.py validate` (reimplements nvrammanager's `-c` rules). Builder: `scripts/70-build-test-images.sh`. The web UI Lua doesn't look at fw-type (`scripts/65`, `66`).
- **Port draft (`port/`):** `ipq5018-archer-air-r5-v1.dts` (AX55 base; RTL8367S DSA with all 5 ports — port0=wan, 1-4=lan, to be trimmed after mapping; bi-color LED 22/11; GPIO17/38 hogs; QCN6122 pd2 + boot-args PCIe0/PD2/GPIO15; Wi-Fi **disabled** on first boot, as on MR80X), `ipq-wifi/board-tplink_archer-air-r5-v1.{ipq5018,qcn6122}` (EU BDFs, `scripts/board2.py`).
- **Remaining:** adding the image recipe (`Device/tplink_archer-air-r5-v1`, `config@…`, `factory.bin := append-ubi | check-size | mercusys-fwup`), the base-files entries (02_network, 11-ath11k-caldata, platform.sh, 09_mount_tp_data) and the ipq-wifi Makefile entry to `~/openwrt` (WSL, main @83fbea0d, feeds ready), then the build and a factory.bin validation.

## 9.7 OpenWrt builds (2026-12-01, untested on hardware)

`~/openwrt` (main @83fbea0d + branch `r5-port`, patches `port/0001-…`, `port/0002-…`), `scripts/77-apply-port.sh`, `78-build.sh`, `83-build-wifi.sh`; verification `82-verify-build.sh`, `84-verify-wifi.sh`.

| | build1 (`images/openwrt-build1/`) | build2 (`images/openwrt-build2-wifi/`) |
|---|---|---|
| Wi-Fi in DTS | disabled | **enabled** (q6v5_wcss, wifi, wifi1) |
| factory.bin sha256 | `84e31c9d…0ebc0` | `56773b82…c6bf7` |
| Container validation | PASS | PASS |
| Common | Linux 6.18.64 arm64; FIT configs `mp03.3`/`-c2`/`-c3`; UBI kernel/rootfs/rootfs_data; first boot: all switch ports in `br-lan`, 192.168.1.1 (`files/etc/uci-defaults/90-r5-all-ports-lan`) | |

## 9.8 Results on hardware (2026-12-01): installed WITHOUT UART, running as AP

| Step | Result |
|---|---|
| build1 `factory.bin` → stock web UI (Local Upgrade, fw-type non-Cloud + salted MD5) | ✅ **Accepted**, OpenWrt booted (MD5 path confirmed on hardware) |
| FIT config | ✅ Boots (3 config names in the FIT) |
| RTL8367S | ✅ `rtl8365mb` recognized it (not family D), CPU link 2.5G/Full; **WAN jack = switch port 0, LAN jack = port 1** |
| First access problem | Not the R5's fault: the PC's Wi-Fi (modem, 192.168.1.0/24) and the cable were in the same subnet + APIPA → access confirmed over IPv6 ULA/link-local |
| build3 sysupgrade | ❌ No `fw_env.config` (R5 was missing from `uboot-envtools`) → stopped before writing anything, harmless. **Fix: `uboot-envtools/files/qualcommax_ipq50xx` + R5** |
| build4 (Wi-Fi on, stock ath11k rings) | ❌ ath11k took ~77 MB host RAM → MemAvailable 15 MB → hang. Recovery: power cycle + SSH caught in the first 60 s → `fw_setenv tp_boot_idx 0` → build1 (no UART/recovery needed) |
| build5 (ath11k low-memory DP rings, `990-ath11k-r5-256m-lowmem-ring-sizes.patch`) | ✅ Both radios up; MemAvailable ~31 MB at idle, ~27 MB with 1 client; no OOM |
| AP test | ✅ R5 gets 192.168.1.250 from the modem, DHCP/RA server off; 5 GHz client 960 Mbps HE80 2SS; **internet works over Wi-Fi** |
| LED | Running = **blue** (GPIO22, "g_wan" in stock); GPIO11 color unconfirmed |

Open items: long-term/heavy-load stability (27 MB margin), fixing the LED color names, trimming the switch ports to 2 (wan=port0, lan=port1), adding `disabled=0` for the Wi-Fi interfaces in the overlay (applied by hand in the test), removing the r5diag test service, a Kconfig for the ath11k low-memory patch for upstream.

## 10. Sub-reports and scripts

| File | Contents |
|---|---|
| `notes/upgrade-findings.md` | nvrammanager flow, signature/MD5/anti-rollback disassembly, flash layout, U-Boot hints |
| `notes/similar-devices-install.md` | AX53 v2 / AX58 v2 / EX511 v2 / MR80X v2 install methods with citations |
| `scripts/00…43-*.sh`, `*.py` | Main flow (setup → decryption → extraction → analysis) |
| `scripts/A-*`, `scripts/B-*` | Upgrade and debug sub-analyses |
| `notes/install.log`, `notes/extract_keys.log`, `notes/binwalk3-build.log` | Setup logs |
