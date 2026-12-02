# How comparable TP-Link and Mercusys IPQ5018 devices got OpenWrt without UART

Scope: web and git research only, done 2026-12-01. No device was contacted. One local, offline check of the R5's own `nvrammanager` (v1.2.2) was added in §5, because it decides whether the best technique found here carries over to the R5.

## Correction to the brief

None of the three target devices (Archer AX53 v2, Archer AX58 v2, EX511 v2) is in **openwrt/openwrt main**. There is no device commit, no `Device/...` recipe in main, and no openwrt.org ToH page for them (checked with `gh search commits/prs` on openwrt/openwrt and a sparse checkout of main at `83fbea0`). All three exist only in the downstream IPQ5018 NSS tree **kuncy7/openwrt-nss-edma** (AX53 v2 and AX58 v2), or in a fork of it (EX511 v2: **gusfm/openwrt-nss-edma**). Their commits and recipes are cited below.

The useful no-UART precedents are in **main**, on sibling IPQ5018 boards:
- Mercusys MR80X v2 (#24919) and TP-Link RE700X (#23982) install directly from the stock web UI.
- TP-Link Archer AX55 v1 (#24197) installs via a telnet-enabled repacked stock image.

These are covered in §4.

---

## 1. Comparison table

| Device | SoC / target (tree) | Stock fw format | OpenWrt install method | Serial needed? | Signature bypass | Revert to stock |
|---|---|---|---|---|---|---|
| **Archer AX53 v2** | IPQ5018 + QCN6122, 256 MB, RTL8367S. `qualcommax/ipq50xx` in **kuncy7/openwrt-nss-edma** only | TP-Link `_sign.bin`. Recent releases are RSA/AES "Cloud" (forum #45). Same board as AX58 v2 | Commit gives **no install section**. The submitter's tests used U-Boot `tftpboot` of the initramfs. Recipe ships `initramfs-factory.ubi` for the AX55-style telnet path | Used by the porter. The AX55-style telnet route should work but is not documented for this board | Same as AX55 v1 (non-"Cloud" `fw-type`, MD5-only) if an unencrypted stock image exists. Not documented | U-Boot web recovery with an official signed image (as AX55). Stock stays in the other slot |
| **Archer AX58 v2** | Same board as AX53 v2. kuncy7 tree, PR #42 | Same family. The base firmware used was `Archer AX58(EU)_V2_240123` | Commit: **"as on the Archer AX55 v1, through a modified stock firmware with telnet."** Tests were done by TFTP initramfs | Not per the commit. The porter used TFTP initramfs for testing | Inherits AX55 v1: patch `fw-type` so it is not "Cloud", fix the salted MD5, flash from the web UI | As AX55 v1 |
| **EX511 v2** | IPQ5018 + QCN6102, 256 MB, RTL8367S-VB (family D). **gusfm/openwrt-nss-edma** (also carried by kuncy7) | ISP-distributed. **No stock image published** | **Serial only**: Ctrl-C in U-Boot, `tftpboot 0x44000000 …initramfs-uImage.itb`, `bootm`, then `sysupgrade -n` | **Yes** | None. U-Boot is not signature-gated for RAM boot | Only by restoring a full NAND backup |
| *ref:* Archer AX55 v1 | IPQ5018, 512 MB. **main**, 8ac63a1c3551 / PR #24197 | 2022/2024 releases legacy unencrypted. 2025 (1.5.10) "Cloud" | Serial **or** no-serial: web-UI flash of a repacked stock image (`fw-type` changed so it is not "Cloud", MD5 fixed), then telnet root, `mtd write` `initramfs-factory.ubi` to the inactive slot, `fw_setenv tp_boot_idx` | No | Non-"Cloud" `fw-type` takes the keyless salted-MD5 branch in `nvrammanager` | Reset+power, PC at 192.168.0.10, `http://192.168.0.1`, official signed image |
| *ref:* **Mercusys MR80X v2** | IPQ5018, 256 MB. **main**, 938f67a519de / PR #24919 | Mercusys fwup container. Stock uses `fw-type:Cloud` | **Stock web UI → Local Update → `…-squashfs-factory.bin`**. No root shell needed | **No** | `factory.bin` written with `fw-type:MR80X` and salted MD5 (`scripts/mercusys-fwup.py`) | U-Boot web recovery (RSA1024-gated) with an official image |
| *ref:* TP-Link RE700X | IPQ5018, 256 MB. **main**, a20047f6ee25 / PR #23982 | "tplink2022" container family | Stock web UI → `…-squashfs-factory-webflash.bin` (`scripts/tplink-re700x-factory.py`). **Not tested end to end** | No (but untested) | Salted-MD5 container with `soft_ver` bumped to 9.9.9 to pass anti-downgrade | Not stated. Stock slot kept as fallback (`tp_boot_idx`) |

---

## 2. Per-device details

### 2.1 TP-Link Archer AX53 v2

- **Tree / commit:** kuncy7/openwrt-nss-edma, commit `7c5a3423070b90ad24a2b11b317200dc2a224a4d` "qualcommax: ipq50xx: add support for TP-Link Archer AX53 v2" (PR **kuncy7/openwrt-nss-edma#44**, author tribhoon, merged 2026-10-26).
  https://github.com/kuncy7/openwrt-nss-edma/commit/7c5a3423070b90ad24a2b11b317200dc2a224a4d
  https://github.com/kuncy7/openwrt-nss-edma/pull/44
  It is mirrored in FlyFish-go/H3C-Magic-NSS under the same hash.
- **Hardware** (commit): "SoC: Qualcomm IPQ5018 … RAM: 256 MiB DDR3L … Flash: 128 MiB SPI-NAND … RTL8367S switch on GMAC1 over 2500base-x … IPQ5018 (2.4 GHz) + QCN6122 (5 GHz, User PD 2)". "The board shares the same PCB layout and hardware as the Archer AX58 v2". Common parts are in `ipq5018-tplink-ax5x-256m.dtsi`.
  WikiDevi's claim that v2 is a BCM6756 (forum thread 190809) is **wrong** for at least this unit, which is an IN v2.80 retail unit with `special_id` 55530000.
- **Image recipe** (`target/linux/qualcommax/image/ipq50xx.mk`, kuncy7 tree):
  ```
  define Device/tplink_archer-ax53-v2
  	$(call Device/FitImageLzma)
  	$(call Device/UbiFit)
  	DEVICE_DTS_CONFIG := config@mp03.3
  	SOC := ipq5018
  	BLOCKSIZE := 128k / PAGESIZE := 2048 / IMAGE_SIZE := 43008k / NAND_SIZE := 128m
  	ARTIFACTS := initramfs-factory.ubi
  	ARTIFACT/initramfs-factory.ubi := append-image-stage initramfs-uImage.itb | ubinize-kernel
  ```
  There is **no `factory` image**: only sysupgrade, initramfs and `initramfs-factory.ubi`. The last is the AX55 artifact, written with `mtd` from a stock root shell into the inactive slot.
- **Install:** the commit message has no Installation section. In the PR, the porter says U-Boot "does put `ubi.mtd=rootfs_1` when booting into slot 1 on the command line but it is not there during tftpboot". So testing was done by U-Boot TFTP RAM boot, which needs serial.
  The board uses the shared AX55 `tp_boot_idx` A/B code in `platform.sh` and the `0:APPSBLENV` uboot-env entry. Expect the AX55 v1 telnet path to apply, but it is undocumented for this board.
- **Signature / downgrade:** not discussed for v2. Forum thread 190809 #45 (akm-04) says TP-Link's recent AX5x releases use an RSA/AES hybrid ("tested on ax53, ax55, ax56, ax57, ax58, ax72").
- **Revert:** not documented. By analogy with AX55: hold Reset at power-on, PC at 192.168.0.10, upload an official signed image at http://192.168.0.1.

### 2.2 TP-Link Archer AX58 v2

- **Tree / commit:** kuncy7/openwrt-nss-edma, commit `8f763c943092029f78990c2ba2b9016585a48268` (PR **#42**, author gabonpivovich-web / Oleg Gavrilov, merged 2026-10-24). Request issue: **#41**.
  https://github.com/kuncy7/openwrt-nss-edma/commit/8f763c943092029f78990c2ba2b9016585a48268
  https://github.com/kuncy7/openwrt-nss-edma/pull/42
- **Hardware** (issue #41): "SoC: IPQ5018, 5 GHz: QCN6122 … RAM: 256 MB, flash: 128 MB SPI-NAND (ESMT F50D1G41LB) … Switch: RTL8367S (family C) … Stock DTB: `AP-MP03.3`".
  "Everything matches the AX55 v1 (partition layout byte-for-byte, switch, GPIO/LEDs, `tp_data`/`0:ART`, A/B boot via `tp_boot_idx`, QCN6122 on user PD 2), except 256 MB RAM … board data". Board data came from `Archer AX58(EU)_V2_240123`.
- **Image recipe:** identical in shape to the AX53 v2 one (`Device/tplink_archer-ax58-v2`, FitImageLzma + UbiFit, `config@mp03.3`, `IMAGE_SIZE := 43008k`, `ARTIFACTS := initramfs-factory.ubi`). **No `factory` image.**
- **Install** (commit message, verbatim):
  > "Installation: as on the Archer AX55 v1, through a modified stock firmware with telnet."

  The PR's "Tested" line says: "initramfs boot over TFTP". So the porter verified the build by RAM boot, and the documented user path is the AX55 trick.
- **Signature bypass:** the AX55 one (§4.1). A *legacy unencrypted* stock image is repacked with its `fw-type` changed from "Cloud", its salted MD5 is fixed, and it is flashed from the stock web UI.
  The brief does not say whether an unencrypted AX58 v2 stock image exists. The 2024 image `240123` that the porter used is a candidate.
- **Revert:** as AX55 v1.

### 2.3 TP-Link EX511 v2

- **Tree / commit:** gusfm/openwrt-nss-edma, branch `ex511-nss`, commit `028b9c8f9b49` "qualcommax: ipq50xx: add support for TP-Link EX511 v2" (Gustavo Foletto Mora, 2026-09-11). It is also present in kuncy7/openwrt-nss-edma, where `ipq5018-tplink-ex511-v2.dts` is in the `ipq50xx-rebase` branch.
  https://github.com/gusfm/openwrt-nss-edma/commit/028b9c8f9b49
  Related upstream driver work: openwrt/openwrt PRs #25101 and #19644 (RTL8367S-VB / RTL8367D family D, tested on EX511 v2).
- **Hardware** (commit): "ISP-distributed AX3000 … IPQ5018 … 256 MB DDR3 … 128 MB SPI NAND (GigaDevice) … Realtek RTL8367S-VB (RTL8367D family), SGMII to gmac1 … QCN6102 5 GHz". UART: "4-pin unpopulated 2.54 mm header … 3.3V TTL, 115200 8N1".
- **Image recipe:**
  ```
  define Device/tplink_ex511-v2
  	$(call Device/FitImageLzma)
  	DEVICE_DTS := ipq5018-tplink-ex511-v2
  	DEVICE_DTS_CONFIG := config@mp03.3
  	KERNEL_IN_UBI := 1
  	IMAGE_SIZE := 37248k
  ```
  **No `factory` image.**
- **Install** (commit message, verbatim):
  > "A serial console is required; there is no web or TFTP recovery path that does not go through U-Boot. Back up the full NAND from U-Boot first: no stock image is published for this device and the backup is the only way back. Put the initramfs image on a TFTP server, interrupt autoboot with Ctrl-C, then:
  > `setenv ipaddr 192.168.1.50` / `setenv serverip 192.168.1.39` / `tftpboot 0x44000000 openwrt-qualcommax-ipq50xx-tplink_ex511-v2-initramfs-uImage.itb` / `bootm 0x44000000` …
  > `sysupgrade -n /tmp/openwrt-qualcommax-ipq50xx-tplink_ex511-v2-squashfs-sysupgrade.bin`"
- **Slots:** the active slot is chosen by the QCA **bootconfig** table (`0:BOOTCONFIG`/`0:BOOTCONFIG1`, `primaryboot`), *not* `tp_boot_idx`. `0:APPSBLENV` ships erased.
  Installs are pinned to slot 0, because U-Boot passes `ubi.mtd=rootfs` "naming the active slot in its own swapped view of the flash" while fixed-partitions always resolves `rootfs` to the first slot.
- **Signature bypass:** none attempted. **Revert:** "Reverting to stock means restoring the NAND backup."
- **Relevance to R5:** low for installing (serial only). Useful for the bootconfig/A-B pitfalls and the 256 MB memory tuning.

---

## 3. Did any of the three use the AX55 trick, or something cleaner?

- **AX58 v2:** explicitly yes, the same AX55 telnet trick ("modified stock firmware with telnet").
- **AX53 v2:** implicitly the same. It has the same board, the same `initramfs-factory.ubi` artifact and the same `tp_boot_idx` code, but no documented install, and the porter used TFTP/serial.
- **EX511 v2:** no. It is serial-only, with a NAND backup as the only way back.
- **None of the three** has a direct "upload OpenWrt in the stock web UI" image. The cleaner technique exists in **main** for **Mercusys MR80X v2** (§4.2) and, untested, for **TP-Link RE700X** (§4.3).

---

## 4. Stock web-UI installs on "fw-type:Cloud" platforms: the mechanism

### 4.1 Archer AX55 v1 (main 8ac63a1c3551, PR openwrt/openwrt#24197)

Commit message, verbatim:
> "A serial-free path (a telnet-enabled resigned stock image flashed from the vendor web UI, then writing the OpenWrt image to the inactive slot) is documented on the device wiki page; that path consumes the initramfs-factory.ubi artifact, which is the initramfs kernel wrapped in a UBI image so it can be written straight into the inactive rootfs partition with mtd from the running stock firmware.
> Recovery to stock: hold Reset while powering on, set the PC to 192.168.0.10, and upload an official signed TP-Link image at http://192.168.0.1."

The mechanism comes from kuncy7/openwrt-ax55-v1 (`FINDINGS.md`, `README.md`) and lmadarassy/tp-link-ax55-fw-hacks (`02-repack.sh`):
- `printf '\x50\x72' | dd of=$firmware bs=1 seek=28 count=2 conv=notrunc` turns `fw-type:Cloud` (the string starts at 0x14, so "Cl" is at 0x1C) into `fw-type:Proud`. Then `md5-fix` rewrites the salted MD5 at 0x04.
- FINDINGS: "U-Boot web recovery = RSA-gated (`nm_fwup.c` `handle_fw_cloud`, RSA1024/2048 + MD5 + SupportList). Rejects OpenWrt and any modified image." and "Runtime web-UI upgrade = MD5 only for the legacy (2022/2024) unencrypted … format".
- It needs an **old unencrypted** stock image as the base. It can only repack plaintext, and the AES key comes from the RSA signature. The AX55 accepted web-UI downgrades.
- After telnet: `mtd erase rootfs; mtd write …-factory.ubi rootfs; fw_setenv tp_boot_idx 0` (fw_env `/dev/mtd7 0x0 0x40000 0x20000`). Use `mtd write`, not stock `ubiformat`, which SIGFPEs.
- U-Boot has no boot counter. It falls back to the other slot only if the FIT fails to *load*.

### 4.2 Mercusys MR80X v2 (main 938f67a519de + b5a84a332358, PR openwrt/openwrt#24919): the clean method

Commit message, verbatim:
> "factory.bin is wrapped in the Mercusys fwup container the stock web UI accepts (scripts/mercusys-fwup.py). The generic tplink-image-2022 container is rejected: the loader picks its verification algorithm from the fw-type string, which that container does not write.
> Installation: In the stock web UI go to Advanced -> System -> Firmware Update -> Local Update, browse for openwrt-qualcommax-ipq50xx-mercusys_mr80x-v2-squashfs-factory.bin and press UPDATE. Tested on stock firmware MR80X(EU)_V2.20_1.1.7 Build 20250415 (Multi-language).
> The U-Boot web recovery does not accept this image: it verifies an RSA1024 signature and has no keyless path. Use the stock web UI."

`scripts/mercusys-fwup.py` header comment:
> "The stock loader selects its verification algorithm from the `fw-type` string in the header: only "Cloud" maps to RSA-2048; any other value falls back to an MD5-only integrity check (salt-seeded, keyless). … Header (0x1014 bytes): [0x000] BE u32 file_len [0x004..0x13] MD5 [0x014] "fw-type:<name>". Payload (@0x1014): interleaved 44-byte records {name[32], base BE, next_off BE, size BE}, data inline after each record; rootfs UBI appended after the last record. MD5: over file[4:] with [0x04:0x14] set to the salt"

The salt is `7a2b15ed9b98596de504ab44ac2a9f4e`.

Recipe: `IMAGE/factory.bin := append-ubi | check-size | mercusys-fwup MR80X`, with `MERCUSYS_SUPPORT_STRING` = `{product_name:MR80X,product_ver:2.0.0,special_id:45550000}` / `…55530000`.

Forum thread https://forum.openwrt.org/t/mercusys-mr80x-v2-working-openwrt-with-patched-ath11k/252380, post 18 (c127dev): "`Cloud` selects RSA signed. Any other value falls back to a keyless MD5 check … a plain `fw-type:MR80X` unsigned image is accepted by the stock firmware."

A/B: "Sysupgrade A/B ping-pongs rootfs/rootfs_1 via tp_boot_idx, switched only after the new slot is fully written. primaryboot stays 0, the stock loader and the button recovery rely on it."

### 4.3 TP-Link RE700X (main a20047f6ee25, PR openwrt/openwrt#23982)

> "From the stock firmware: openwrt-...-squashfs-factory-webflash.bin via the TP-Link web UI (System -> Firmware Upgrade). scripts/tplink-re700x-factory.py wraps the rootfs UBI into the stock "nvrammanager" upload container … the stock flasher writes it into the inactive dual-boot slot. This path has not been tested end to end … keep UART at hand for a first install."

The script uses the same salt and `MD5(salt + image[0x14:])`, with a `FwUpTbl` table at 0x1014 and data at 0x1814. It sets `soft_ver:9.9.9 Build 20991231 Rel. 99999` "so the image always passes the stock anti-downgrade check".
The stock U-Boot passes a slot-correct `ubi.mtd=` (rootfs / rootfs_1 per `tp_boot_idx`). The DTS appends `root=/dev/ubiblock0_1`.

### 4.4 Other no-UART precedents (root shell first, then `mtd`/`ubiupdatevol`)

- **Mercusys H90X v1** (main f3c0b2cc79fd): a guest-network SSID set to `""; $(telnetd -l /bin/sh)` gives a root shell on port 23. Then check `fw_printenv tp_boot_idx`. U-Boot recovery is at 192.168.0.1 (browser upload unreliable, use curl with the form field `firmware`).
- **Archer AX80 v1 EU** (filogic) and AX53 v1: config-backup import command injection (CVE-2022-30075, `tplink.py`), after downgrading through TP-Link recovery. Forum: https://forum.openwrt.org/t/tp-link-ax80-v1-eu-enable-telnet-to-install-openwrt-without-uart/247036. Referenced by defencore/openwrt_tp-link_archer_ax53_eu_1.0.
- **Omada EAPs** (EAP610-Outdoor, EAP620 HD v1–v3, EAP660 HD): `web-ui-factory.bin := append-ubi | tplink-image-2022`. This is a different product line with no Cloud header.
- TP-Link U-Boot "httpd recovery" (192.168.0.1, PC 192.168.0.x) on this platform family is **RSA-gated in every documented case** (AX55 v1, MR80X v2). It is only a way back to stock, never a way in.
- Devices whose commits mention `tp_boot_idx` / `rootfs_1`:
  - IPQ5018: AX55 v1, AX53 v2, AX58 v2, RE700X, MR80X v2, EAP650-Outdoor.
  - MediaTek `ubi0`/`ubi1` scheme: AX80 v1, EAP683-LR, MR80X v3, MR85X, H90X, EX820v.

---

## 5. Does the MR80X technique apply to the R5? Offline check of R5 v1.2.2 `nvrammanager`

File: `~/r5work/A-work/rootfs122/usr/bin/nvrammanager` (WSL), with the existing disassembly at `~/r5work/A-work/nvram122.dis`. No device was involved.

- The strings are the same family as AX55/MR80X: `Cloud`, `fw-type:%255[^"…`, `fw_type_name : %s`, `md5 verify error!`, `md5 verify ok!`, `md5 or cloud-func verify ok!`, `handle_fw_cloud`, `CheckUpgradeFile`. v1.1.6 has the same strings.
- **Dispatch at 0x1f498–0x1f668:**
  1. `sscanf(hdr+0x14, "fw-type:%255[^…]")`.
  2. Walk the table at `0x468b4` (12-byte entries `{name*, mode, handler*}`). The table holds **one** entry: `{"Cloud", 2, 0x1f13c}`, then a NULL terminator.
  3. If no name matches, the code calls `set_mode(1)` (0x1f0e8, a global at 0x46b20).
  4. In mode 1 it saves the MD5 at hdr+4, overwrites it with the 16-byte salt at `0x468d0` = **`7a2b15ed9b98596de504ab44ac2a9f4e`**, computes MD5 over `file[4:]`, and compares. Otherwise it calls the Cloud/RSA handler.

  This is **exactly the keyless MD5 fallback** that MR80X and AX55 exploit, and it is still present in R5 1.2.2.
- **Anti-downgrade** (`nm_checkSoftVer`, 0x138a8–0x13c1c): it runs `getfirm COUNTRY`. Only for country `SG` does it compare major.minor.patch. For all other countries it rejects only if the current major.minor is greater than the new major.minor.
  So "1.2.2 cannot be downgraded" means the image's `soft_ver` must be ≥ 1.2. An OpenWrt image just claims `soft_ver:9.9.9`, as RE700X does.
- `nm_checkSupportList` must see `{product_name:Archer Air R5,product_ver:1.0.0,special_id:45550000}` (EU).
- **The R5's decrypted inner layout is already the MR80X fwup record layout:**
  - a `support-list` record at 0x1014 with its data at 0x1040,
  - a `soft-version` record,
  - the UBI appended after the last record (r5-analysis.md §2.2).

  So `scripts/mercusys-fwup.py` with `--fw-type <anything but Cloud>`, an R5 support list and `--soft-ver 9.9.9 …` should produce an image of the shape `nvrammanager -c` accepts.
- **Not yet verified (risks):**
  1. The web UI's Lua side (`luci/controller/admin/firmware`, `model/fmup.lua`) may reject non-Cloud images before calling `nvrammanager`. Its bytecode has not been read for this.
  2. How `upgradeFirmware` writes a non-Cloud image: which slot, whether it expects specific UBI volume names (`kernel`, `ubi_rootfs`, …), and whether it flips `tp_boot_idx`.
  3. Whether the board's secure-boot fuse is blown. This has not been seen on AX55, AX53 v2, AX58 v2 or MR80X v2, which all boot unsigned FITs.
  4. `usr/sbin/rootfs-backup` (`nvrammanager -b`, 20 min after boot) copying the running slot over the other one.
  5. U-Boot recovery stays RSA-gated, so a bad flash that leaves *both* slots unbootable could only be recovered with an official signed image through 192.168.0.1. Keep the stock slot intact.

## 6. Sources

- openwrt/openwrt commits:
  - 8ac63a1c3551 (AX55 v1, PR #24197)
  - 938f67a519de and b5a84a332358 (MR80X v2, PR #24919)
  - a20047f6ee25 (RE700X, PR #23982)
  - f3c0b2cc79fd (H90X)
  - 6bfb30539407, 8b24289a5267 (AX80 v1)
  - ec116e3b3e7a (EX820v)
  - f1749142ca59 (EAP683-LR)
  - b2648d89517c (MR85X)
  - 7921e48d4357 (MR80X v3)
- openwrt/openwrt PRs #25101, #25153, #19644 (EX511 v2 switch testing by gusfm).
- kuncy7/openwrt-nss-edma: commits 8f763c94 (AX58 v2) and 7c5a3423 (AX53 v2); PRs/issues #41, #42, #44; `README.ipq50xx.md` (branch `c3po-tag-8021q`).
- gusfm/openwrt-nss-edma commit 028b9c8f9b49 (EX511 v2).
- kuncy7/openwrt-ax55-v1 (`README.md`, `FINDINGS.md`); lmadarassy/tp-link-ax55-fw-hacks (`02-repack.sh`).
- Forum threads: 252380 (MR80X v2), 190809 (AX53), 249493 (AX23 v2), 247036 (AX80 telnet).
- defencore/openwrt_tp-link_archer_ax53_eu_1.0; Jick238/experimental-openwrt-archer-ax53.
- openwrt.org wiki pages were blocked by Anubis and could not be read; the commit messages quote the relevant steps.
