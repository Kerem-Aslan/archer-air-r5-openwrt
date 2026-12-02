# Archer Air R5 v1 — firmware upgrade / signature / anti-rollback findings (static)

Scope: static, offline analysis of stock **v1.2.2** (`air_r5-up-all-ver1-2-2-P1[20260528-rel15418]`) and,
for comparison, **v1.1.6**. Nothing was executed, and no device was contacted. Tools used: readelf, objdump
(`arm-linux-gnueabi-objdump`), strings, xxd, python3 -I. Every helper script is `scripts/A-*.sh|py`.
The raw evidence dumps are in `notes/A-work/` (disassembly of the key functions is in
`notes/A-work/nvram122-keyfuncs.dis.txt`, and the `.data` dump is in `notes/A-work/nvram122-data.txt`).

> **Extraction caveat.** TP-Link's UBIFS sets `default_compr = 3`. Upstream ubi_reader treats 3 as zstd, but
> TP-Link uses it for **XZ** (data nodes start with `fd 37 7a 58 5a 00`). The original extraction was therefore
> ~70 % zero-filled: 1957 of 2755 files were all zeros (checked with `A-03-integrity.sh`). I re-extracted it
> privately with `A-08-ubifs-extract.{sh,py}`, which monkey-patches ubi_reader's `decompress()` on a copy of
> the package. That run found 16465 XZ nodes and 0 zero files. The coordinator also re-extracted
> `~/r5work/extracted/v1.2.2/rootfs-ubifs/` with `scripts/patch_ubireader_xz.py`. Both trees are identical
> (`nvrammanager` md5 `052a34ce…` in both, from `A-27`). **ubi_reader needs that XZ patch for this firmware.**

---

## Q1 — Which components verify and write firmware (call chain)

| Component | Type | Role |
|---|---|---|
| `usr/lib/lua/luci/controller/admin/firmware.lua` | Lua 5.1 bytecode | Web endpoint (`admin/firmware?form=upgrade`, upload field `image`). It writes the upload to `/tmp/firmware.bin`, checks free memory, then calls `luci.model.fmup.upd_fm()` |
| `usr/lib/lua/luci/model/fmup.lua` | Lua bytecode | `upd_fm(path)`: `nvrammanager -c "%s" > /dev/console`. On success it calls `fork_exec('/sbin/sysupgrade "%s"')`. `cloud_up()` does the same for `/tmp/cloud_up.bin` |
| `sbin/sysupgrade` + `lib/upgrade/platform.sh` | sh | `platform_check_image()` always returns OK ("Platform image check OK"). `platform_do_upgrade()` → `nvrammanager -u $@` (run from a ramfs when `upgrade_type=ramfs_up`) |
| **`usr/bin/nvrammanager`** (ARM EABI5, musl, not PIE, stripped, **no libcrypto**) | ELF | **All verification and flashing happens here**: header/length checks, fw-type dispatch, MD5 or RSA-PSS+AES, support-list, soft-version (anti-rollback), `ubiformat` into the inactive slot, and `fw_setenv tp_boot_idx` |
| `sbin/cloudupgrade`, `sbin/cloudupgrade_nor` | Lua | `fmup.upd_fm("/tmp/cloud_up.bin")` / `fmup.cloud_up(...)` |
| `usr/sbin/cloud_upgrade`, `usr/sbin/dut_auto_upgrade`, `usr/sbin/smart_home_upgrade` | Lua/sh | Auto-upgrade (cron from `/etc/init.d/auto_upgrade`) → `cloud_account.cloud_fw_upgrade()` downloads from the TP-Link cloud/CDN to `/tmp/cloud_up.bin` → `firmware.upgrade_fwup_check()` → the same `nvrammanager` path |
| `usr/sbin/cloud_fw_download_monitor`, `usr/sbin/manual_fw_download_monitor` | ELF | Watchdogs that call `nvrammanager -c` / `-u` and print "restore!!!" on failure |
| `usr/sbin/fwv2_upgrade_timer` | sh | After 30 min, deletes `/tmp/cloud_up.bin`, `/tmp/fw_check_status` and `/tmp/firmware_checked` ("This flag is created in nvrammanager -c process") |
| `usr/sbin/wlanfw-upgrade.sh` | bash | QCA script that rebuilds a squashfs from **local** WiFi firmware files into a `wifi_fw` UBI volume. Not reachable from the web UI and does no signature checks |
| `usr/bin/tddp` | ELF | Only `nvrammanager -r/-w/-e -p <ptn>` for MAC/PIN/device-id/product-info/keys. **It has no firmware-upgrade command** |
| `usr/sbin/rootfs-backup` (`S99rootfs_backup`) | sh | 20 minutes after boot: `nvrammanager -b`, which copies the running slot to the other slot when the CRC differs ("need backup for crc of backup is wrong") |

Call chain from the web UI:

```
Web UI upload → firmware.lua (writes /tmp/firmware.bin)
  → fmup.upd_fm() → `nvrammanager -c /tmp/firmware.bin`          (main @0x1e928, -c → 0x1e590 → CheckUpgradeFile 0x1f704)
       success → `touch /tmp/firmware_checked`
  → `/sbin/sysupgrade /tmp/firmware.bin` → platform_do_upgrade → `nvrammanager -u /tmp/firmware.bin`
       → nvrammanager_upgradeFirmware 0x1e3d0: open, size check, mmap(PROT_RW, MAP_SHARED)
       → upgradeFirmware 0x1f388 (same checks as -c)
       → nm_buildUpgradeStruct 0x13c1c (support-list, soft-version)
       → nm_upgradeFwupFile 0x1455c → nm_checkBootAlter (/proc/cmdline contains "mtd=rootfs_1"?)
            → nm_upgradeUbiImg 0x14418: `ubiformat /dev/mtd%d -y -f <file> -o <ubi_off> -S <ubi_len> -F /tmp/ubiflag`
              into the INACTIVE slot (rootfs_1 if running from rootfs, else rootfs)
            → `fw_setenv tp_boot_idx 1` (nm_addBootAlter) or `fw_setenv tp_boot_idx` (nm_removeBootAlter → 0)
       → `rm -f /tmp/firmware_checked`, unlink file, `reboot`
```

---

## Q2 — Signature checks. Is there still a non-RSA / MD5-only branch?

### Header checks in `upgradeFirmware` (0x1f388) and `CheckUpgradeFile` (0x1f704), which are the same code
1. `hdr_len = ntohl(file[0x00])`. Both `file_len` and `hdr_len` must be in `(0x1813, 0x3701814]`, and
   `file_len >= hdr_len`. Otherwise it prints "The file's length is bad" (err 0x4651). From then on, `hdr_len` is used.
2. `sscanf(file+0x14, "fw-type:%255[^\"\t\r\n]")` → `fw_type_name`.
3. The code walks a **fw-type table at `.data` 0x468b4**. Each entry is `{char *name; int flag; int (*handler)(buf,len)}`:
   ```
   0x468b4: 24 53 03 00 | 02 00 00 00 | 3c f1 01 00   -> {"Cloud"@0x35324, 2, handle_fw_cloud@0x1f13c}
   0x468c0: 00 00 00 00 | 00 00 00 00 | 00 00 00 00   -> terminator
   ```
   If the name matches, it calls `set_flag(entry.flag)` (0x1f0e8, global 0x46b20). **If the table end is reached
   (any other fw-type), it calls `set_flag(1)`**.
4. `if (get_flag() == 1)` → **MD5-only branch**. It saves `file[4:20]`, copies the 16-byte salt at `.data`
   0x468d0 over it, runs `md5(file+4, hdr_len-4)` and compares with the saved value (0x14b00 → MD5Init at 0x15014,
   `movw r3,#0x2301`). This equals `MD5(salt ‖ file[0x14:hdr_len])`, the classic tplink-safeloader scheme.
   It prints "md5 verify ok!" / "md5 verify error!".
   **Otherwise** it calls `entry.handler` = `handle_fw_cloud` (RSA). It prints "Verify error!" / "md5 or cloud-func verify ok!".
5. Then `nm_buildUpgradeStruct(file+0x1014, hdr_len-0x1014)`, and for `-u` also `nm_upgradeFwupFile`.

Disassembly excerpt (`CheckUpgradeFile`):
```
1f820: movw r1,#0x53d4 ; movt r1,#3     ; "fw-type:%255[^\"\t\r\n]"
1f82c: bl sscanf
1f844: movw r3,#0x68b4 ; movt r3,#4     ; fw-type table
1f86c: mov r0,#1 ; bl 1f0e8             ; end of table -> flag = 1
1f88c: bl strcmp ; ... ldr r3,[r3,#4] ; bl 1f0e8   ; match -> flag = entry.flag (2 for "Cloud")
1f8c4: mov r0,#0 ; bl 1f0e8 ; cmp r3,#1 ; bne 1f998 ; flag != 1 -> call handler (RSA)
1f8fc: movw r3,#0x68d0 ; movt r3,#4     ; salt 7a2b15ed…, copied over file[4..20]
1f930: bl 14b00                         ; md5(file+4, len-4) == saved?
1f998: ldr r3,[r3,#8] ; blx r3          ; handle_fw_cloud
```

### `handle_fw_cloud` (0x1f13c): RSA
- The key size comes from the byte at `file[0x112]` (low byte of BE u32 at 0x110): `2` → 256-byte signature (RSA-2048), else 128 (RSA-1024).
- The signature at `file[0x130]` is copied out, and `file[0x130 .. +sigsize]` is **zeroed** before hashing (restored afterwards).
- **RSA-2048 PSS** ("[handle_fw_cloud, 104]: RSA2048 PSS") → 0x227b4(key2048, file+0x14, hdr_len-0x14, sig, 0x100)
  → 0x22558 → PSS verify 0x22088: `EM[last]==0xbc` (Error 1), MGF1 unmask and padding check (Error 2), and
  hash `H' == H` with hLen 32, i.e. SHA-256 (the SHA-256 IV appears at .data 0x46bf8) (Error 3).
- **AES decrypt inside the PSS verifier.** After a successful hash compare, if the PSS salt length is > 32 and
  `file[0x254..0x268]` is **not** already the inner magic `aa55 9dd1a8c88331c969fbbfbcf0d43270c7 55aa` (literal at
  0x35cf4), it derives an AES-128 key from the PSS salt (0x1752c, 128-bit key schedule; AES T-tables are in .rodata)
  and **CBC-decrypts in place** `file[0x230 .. 0x230 + ((len-0x21c) & ~15)]`, with the IV taken from salt+16 (0x18cf4).
  The file is `mmap(…, PROT_READ|PROT_WRITE, MAP_SHARED)`, so the decrypted payload is written back to
  `/tmp/firmware.bin`. This matches tp-link-decrypt.
- **RSA-1024 PKCS#1 v1.5** ("RSA1024 PKCS") over `MD5(file[0x14:])` (0x14aac, then 0x22718). Before this it runs
  `popen("getfirm COUNTRY","r")`, and if the result starts with `"SG"` it prints "SG doesn't support RSA1024, just
  return false". So the 1024-bit legacy-signed path still exists for non-SG units, but it still needs TP-Link's private key.
- **Side note (local-only weakness).** In the PSS verifier, `if (access("/tmp/firmware_checked",F_OK)==0)` sets a global
  that **skips the hash comparison (Error 3)**. `-c` creates this flag and `-u` deletes it. This lets `-u` re-verify
  an already-decrypted file, but anyone who can write `/tmp` could abuse it. It is not reachable remotely.

### Embedded public keys (only in `nvrammanager`, `.data`)
- @0x468e0 (RSA-1024, MS PUBLICKEYBLOB, base64):
  `BgIAAACkAABSU0ExAAQAAAEAAQD9lxDCQ5DFNSYJBriTmTmZlEMYVgGcZTO+AIwmdVjhaeJI6wWtN7DqCaHQlOqJ2xvKNrLB+wA1NxUh7VDViymotq/+9QDf7qEtJHmesjirvPN6Hfrf+FO4/hmjbVXgytHORxGta5KW4QHVIwyMSVPOvMC4A5lFIh+D1kJW5GXWtA==`
- @0x469ac (RSA-2048, MS PUBLICKEYBLOB, base64):
  `BgIAAAwkAABSU0ExAAgAAAEAAQCdocMdSvAkLmNelNXLolhx4/OqVrxm6g1XCIlMdTgWAAbA4GkSZbU4juBCWdUgc7oYCinkzpjttbZpFY1FS1GfYAiga2S9czL3tB2+7YMcwozwXW504nXGEJ5ShmvvZy6iu/N54hFauwram8Sbc7ax1sJ1rRA78jWz7i1mX/AeIPgWw336DQeYhAyZlFjVGkyFK1miLDgDeMmejJVZu3v3iu6VyuyVSGngRP+RyROzjvefY45kBM3h+2HM9oF3BkeUvS6TMasCmgMQEepVOLLcgbPlogmpxxlFRxTm0sjyIIhMj422ClU06ze31E+TBwtFiagwfw85f+gqzsOIo8e2`
  This is identical to tp-link-decrypt's `RSA_1` (`notes/extract_keys.log`).
- Both keys and the salt appear in v1.1.6 as well.

---

## Section — "MD5 path still open?" (comparison with lmadarassy/tp-link-ax55-fw-hacks)

The AX55 hack (`tools/tp-link-ax55-fw-hacks`) works like this:
- `01-unpack.sh` keeps `header.bin = file[0 : offset("UBI#")]`.
- `02-repack.sh` rebuilds the UBI, writes `\x50\x72` ("Pr") at **0x1C** (`fw-type:Cloud` → `fw-type:Proud`),
  and runs `md5-fix`.
- `md5-fix` writes the BE file size at 0x00 and `MD5(7a2b15ed… ‖ file[0x14:])` at 0x04.

**(a) Does the code still branch on the fw-type string / 0x1C?** — **Yes.** In v1.2.2 `nvrammanager`, the only
known type is `"Cloud"` (flag 2 → RSA handler). **Any other string**, including "Proud", an empty string or a missing
`fw-type:` line, ends the table walk and sets flag = 1, which selects the **MD5-only branch**. Bytes 0x1C/0x1D are the
first two letters of the type name (`0x14 + strlen("fw-type:")`), so "Pr" flips the branch exactly as on AX55.
v1.1.6 has the same code (`fw-type:` refs 0x1f0f0/0x1f470, `handle_fw_cloud` at 0x1ed8c). This is the same as the
AX55 2022/2024 firmware.

**(b) Is the salt present and used?** — **Yes.** The raw bytes `7a2b15ed9b98596de504ab44ac2a9f4e` sit at
`.data` 0x468d0 (file offset 0x268d0) in v1.2.2, and at 0x263a0 in v1.1.6. Reversed-order and hex-text forms were
searched and are not present. No other file in either rootfs contains it (`A-18-misc.sh`). It is used only in the
MD5 branch, as the outer-header MD5 over `file[0x14:hdr_len]`, with the 0x04 field temporarily replaced by the salt.

**(c) Is RSA unconditional? Is AES required?** — **No, and no.** RSA (and with it AES decryption, which is
implemented *inside* the PSS verifier) only runs for `fw-type == "Cloud"`. The MD5 branch performs **no RSA and no
decryption**, so a non-Cloud image must carry a **plaintext** payload, i.e. the layout of the *decrypted* image with
the 0x1014 partition chain and the UBI. Nothing outside `nvrammanager` inspects the image: `platform_check_image`
returns 0, and fmup/firmware.lua only call `nvrammanager -c` and check free memory.

**Verdict: OPEN.** Static confidence that `nvrammanager` 1.2.2 accepts a `fw-type:Proud` + salted-MD5 plaintext
image is **high**. Confidence that the web-UI chain delivers such an image to it unmodified is **medium-high**:
the Lua is bytecode and was read only through its strings. Nothing has been tested on hardware.

**Why the genuine header MD5 does not match.** In Cloud images, the 16 bytes at 0x04 are **never checked**: the
MD5 compare is only reachable when flag == 1. I tried about 400 variants on the encrypted and decrypted 1.2.2 and
1.1.6 images (`A-22-md5hunt.py`): start offsets 0/4/0x14/0x110/0x130/0x230/0x250/0x254/0x300/0x1000/0x1014;
4 end offsets; signature zeroed or not; field replaced by salt; salt as prefix, as suffix, or absent. **None
matched.** It is probably computed by TP-Link's build tool at an intermediate stage, before the
signature/inner-header/encryption are inserted. This is unknown, and it does not matter for the bypass because
md5-fix recomputes the field for the modified file.

**Practical consequences, recipe level (not executed):**
1. Start from `decrypted/r5-v1.2.2.dec`. Keep `file[0:0x125b]`, which contains the outer header and the 0x1014 chain
   `support-list`(0x2c/0x1cb/0x19f) → `soft-version`, followed by `UBI#` at 0x125b. Append the new UBI image, which
   needs volumes `kernel` (FIT) + `ubi_rootfs`, 2048-byte min-I/O and 128 KiB PEB like stock.
2. Write "Pr" at 0x1C, then run `md5-fix` (BE size at 0x00, salted MD5 at 0x04).
3. Constraints: total size must be in (0x1813, 0x3701814], i.e. 55 MiB at most. The UBI must fit in a 0x2a00000
   (42 MiB) slot. The support-list must still contain the unit's `product_name/product_ver/special_id` (EU = `45550000`).
   The `soft-version` entry must exist and parse as `soft_ver:%d.%d.%d`.
4. Because the soft-version check is **skipped** for non-Cloud images (see Q3), the same trick would also allow
   "downgrading" to a repacked 1.1.6.

---

## Q3 — Anti-rollback ("cannot be downgraded")

`nm_buildUpgradeStruct` (0x13c1c):
```
13c44: bl readPtnFromBuf("support-list") ; 13c9c: bl nm_checkSupportList(0x13760)  -> always
13ce0: bl readPtnFromBuf("soft-version")
13d18: mov r0,#0 ; bl 1f0e8 (get_flag) ; cmp r3,#2 ; bne 13d7c   <-- soft-version check ONLY for "Cloud"
13d4c: bl nm_checkSoftVer(0x138a8) ; ==0 -> "software version dismatched" -> fail
```
`nm_checkSoftVer` (0x138a8) works as follows:
- new = `sscanf(img soft-version, "%d.%d.%d")`, cur = the flash/rootfs `soft-version` (`soft_ver:1.2.2 Build 20260528 rel.15418`).
- `popen("getfirm COUNTRY")`. If it starts with "SG", the code prints " SG: (curFw_ver, newFw_ver) == (%d.%d.%d, %d.%d.%d)" and
  rejects any image where new < cur over all 3 components ("SG firmwave not supports").
- **Other countries:** it prints " (curFw_ver, newFw_ver) == (%d.%d, %d.%d)" and rejects the image if `cur.major > new.major` or
  (`==` and `cur.minor > new.minor`). The patch level is ignored.
- If `popen`/`fgets` fails, the function returns OK (fails open).

What this means:
- 1.2.x → 1.1.x is refused (minor 2 > 1). That is the release-note "cannot be downgraded". The mechanism is the same
  as in v1.1.6, whose 0x13678 compares `%d.%d.%*s` major.minor and is also gated on flag == 2 (`A-20-v116.sh`).
  1.2.2 adds only the SG 3-part compare and the SG RSA1024 refusal.
- There is **no** fuse, U-Boot env, "min version" or rollback counter in the rootfs. `fw_id` (in soft-version) is not
  referenced by `nvrammanager`. No "rollback"/"anti"/"min_ver" strings were found.
- Other 1.2.2-only strings in nvrammanager: "Factory mode not enabled, pre check writing to %s failed!" for
  `default-mac/device-id/product-info/radio_bk/radio_sec_bk/wireless-key/login-key` (identity partitions are now
  write-protected outside factory mode), "rm -f /tmp/firmware_checked", "%d.%d.%d" (SG), and the "sizeof signbuf %zu" format.
- The partition-table diff 1.1.6 → 1.2.2 only adds `33=https_cert` and changes the source type of `auc_data`.
- **Anti-rollback is a software check in `nvrammanager`, and it applies only to Cloud (RSA) images.**

---

## Q4 — Flash layout

- **NAND, 128 MiB** (`etc/partition_config/partition-table`: `total=34,flash=128M`; this is text, not binary).
  PEB 128 KiB, min-I/O 2048 (the UBI headers agree).

```
0  SBL1        0x00000000 0x080000   sbl1_nand.mbn
1  MIBIB       0x00080000 0x080000   nand-system-partition-ipq5018.bin
2  BOOTCONFIG  0x00100000 0x040000      3 BOOTCONFIG1 0x00140000 0x040000
4  QSEE        0x00180000 0x100000   tz.mbn
5  DEVCFG      0x00280000 0x040000      6 CDT 0x002c0000 0x040000 (cdt-AP-MP03.3_512M16_DDR3_LM256)
7  APPSBLENV   0x00300000 0x080000   (U-Boot env)
8  APPSBL      0x00380000 0x140000   openwrt-ipq5018-u-boot.mbn
9  ART         0x004c0000 0x100000      10 TRAINING 0x005c0000 0x080000
11 rootfs      0x00640000 0x2a00000  root.ubi   (slot 0, 42 MiB)
12 rootfs_1    0x03040000 0x2a00000             (slot 1, 42 MiB)
13 tp_data     0x05a40000 0x840000   tp_data.ubi
14..33: logical partitions (default-mac, pin, device-id, product-info, soft-version, support-list, profile,
        partition-table, *-config, certificate, radio_bk, radio, auc_data, https_cert) stored as files in
        /tp_data/, or in /etc/partition_config/ in the rootfs
```
This matches the AX55 layout through tp_data. The region above 0x6280000 (about 29.5 MiB) is not described in the
partition table. `lib/fs/fs_common.sh` mounts the UBI volumes/MTDs `tp_data`, `radio` and `data`
(`etc/tp_data.sh mount_tpdata`), so a `radio`/`data` MTD probably exists as on AX55, but this needs `/proc/mtd`.

- **Dual slot: yes.** `nm_checkBootAlter` (0x14090) looks for `mtd=rootfs_1` in `/proc/cmdline`:
  - absent → it writes **rootfs_1** and runs `fw_setenv tp_boot_idx 1`
  - present → it writes **rootfs** and runs `fw_setenv tp_boot_idx` (unset = 0)
  
  `nvrammanager -b` (rootfs-backup, about 20 minutes after boot) re-syncs the other slot.
- Writing is done by `ubiformat /dev/mtdN -y -f <upgrade file> -o <0x1014+ubi_off> -S <len-ubi_off> -F /tmp/ubiflag`.
  This is a TP-Link-patched ubiformat with a `-F` flag file.
- `/etc/fw_env.config` is **generated at first boot** by `etc/uci-defaults/30_uboot-envtools`. Its format is
  `/dev/<APPSBLENV mtd> 0x0 0x40000 <erasesize> <sectors>`, with the NAND env size hard-coded to 0x40000. For erase
  0x20000 this gives the same `… 0x0 0x40000 0x20000 0x2` as AX55. The mtd number is not confirmed (mtd7 if the order matches).
- Stock UBI volumes in the update: `kernel` (static, FIT) and `ubi_rootfs` (dynamic, **UBIFS with XZ**, not squashfs).
  `ubi_rootfs_data` is the overlay (`lib/preinit/40_mount_ubifs`). It is created at runtime and is not in the image.

## Q5 — U-Boot hints

- **The bootloader is not in the update image.** The chain contains only `support-list`, `soft-version` and the UBI
  (kernel FIT + rootfs). There are no SBL/APPSBL/MIBIB images. The partition table names `openwrt-ipq5018-u-boot.mbn`,
  so it is QSDK U-Boot.
- The rootfs has no U-Boot recovery/TFTP strings. `etc/preinit` failsafe uses the OpenWrt default 192.168.1.1. Only
  `fw_printenv`/`fw_setenv` (uboot-envtools) and `tp_boot_idx` (used by `nvrammanager`) appear. Env variable name:
  `tp_boot_idx`. `config_name` is not referenced.
- By AX55 analogy, which is **unverified** for R5, expect web recovery at 192.168.0.1 that is RSA-gated in
  `nm_fwup.c handle_fw_cloud` and checks `tp_boot_idx` with fallback to the other slot. Checking this needs the R5 GPL
  U-Boot source or a flash dump.

## Q6 — Can a self-made image pass any upgrade path?

| Path | Assessment | Confidence |
|---|---|---|
| **Web UI manual upgrade** (`firmware.lua` → `nvrammanager -c/-u`) | **Yes, via the MD5 branch:** a non-"Cloud" fw-type, salted MD5, plaintext payload and stock support-list. RSA, AES and the soft-version (anti-rollback) check are all skipped. This is the AX55 `md5-fix` method unchanged, applied to the *decrypted* R5 layout | High (code), not HW-tested |
| Cloud / auto-upgrade (`cloud_upgrade`, `dut_auto_upgrade`, `smart_home_upgrade`) | The image comes from the TP-Link CDN over HTTPS. It uses the same `nvrammanager`, so the code would also accept an MD5 image, but injecting one means controlling the download (cert-pinned `cloud-https`/`cloud_download`; not analysed) | Low relevance |
| tddp | No upgrade command (only partition r/w of ID data, now factory-mode gated) | High |
| U-Boot web/TFTP recovery | Not in the image. By AX55 analogy RSA-gated | Unknown |
| RSA paths | Need TP-Link private keys (2048 PSS / 1024 PKCS) | High |

Open questions and risks:
- The Lua bytecode (`firmware.lua`, `fmup.lua`) was only string-scanned, not decompiled. I found no header parsing
  in it, but a hidden size/extension gate cannot be ruled out. `upgrade_flash_size` comes from `/etc/profile.d`.
- The mtd numbering and the area above 0x6280000 (`radio`/`data`) are not known.
- Whether the R5's U-Boot falls back to the other slot when the FIT fails to load is unknown (AX55 GPL U-Boot does).
  Secure-boot fuse state is also unknown.
- `getfirm COUNTRY` decides the SG-only stricter rules. An EU unit is not SG.
- The MD5 branch must work on 1.2.2 itself. A first test could repack **stock 1.2.2** unchanged except for "Pr" plus
  md5-fix, which is low risk since it installs the same firmware into the other slot.

---

## Commands / scripts (all under `D:\archer-r5-openwrt\scripts\`, run as
`MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-26.04 -- bash /mnt/d/archer-r5-openwrt/scripts/<name>`)

| Script | Purpose |
|---|---|
| `A-01-survey.sh` | find upgrade-related files |
| `A-02-lua.sh`, `A-03-integrity.sh` | detect the zero-filled UBIFS extraction |
| `A-04-ubifs-check.sh`, `A-05-ubireader-env.sh`, `A-06-reextract.sh`, `A-07-show-misc.sh` | diagnose compr type 3 |
| `A-08-ubifs-extract.sh` + `.py` | private XZ-aware re-extraction → `~/r5work/A-work/rootfs122` |
| `A-09-cat-scripts.sh <paths…>` | print rootfs scripts |
| `A-10-lua-strings.sh` | strings of fmup/firmware/upgrade Lua bytecode (→ `notes/A-work/a10.txt`) |
| `A-11-nvram-strings.sh` | nvrammanager NEEDED and string diff 1.1.6 vs 1.2.2 |
| `A-12-catfile.sh`, `A-13-elfinfo.sh` | helpers / ELF layout (.data vaddr = file off + 0x20000, text = +0x10000) |
| `A-14-xref.sh` + `.py` | string → code xref (movw/movt + literal pools) |
| `A-15-grepdis.sh` | grep the objdump output |
| `A-16-funcdump.sh` + `.py <hexaddr…>` | annotated function disassembly (→ `notes/A-work/nvram122-keyfuncs.dis.txt`) |
| `A-17-data.sh` | fw-type table, salt, keys (→ `notes/A-work/nvram122-data.txt`) |
| `A-18-misc.sh` | salt search (raw/rev/hex), country literals, partition-table head |
| `A-19-ptable.sh` | partition-table, soft-version, support-list, product-info, env-tool refs |
| `A-20-v116.sh [xref] …` | same xref/dump for v1.1.6 |
| `A-21-hdrscan.sh/.py` | header fields of all .bin/.dec |
| `A-22-md5hunt.sh/.py` | header-MD5 coverage search (no match) |
| `A-23-callers.sh`, `A-24-monitors.sh` | callers of nvrammanager/sysupgrade, tddp, recovery hints, web JS |
| `A-25-fwup-ptn.sh/.py` | 0x1014 partition chain in decrypted images |
| `A-26-ubivols.sh` | UBI volume table of the stock update |
| `A-27-final-checks.sh` | tree identity check, rootfs_data / fs_common |
