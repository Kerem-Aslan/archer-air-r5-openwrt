# OpenWrt for the TP-Link Archer Air R5 v1

OpenWrt port for the **TP-Link Archer Air R5 v1 (EU)** (IPQ5018, QCN6122,
RTL8367S, 256 MiB RAM, 128 MiB SPI-NAND). It installs **from the stock web
UI, without opening the case or UART**. Images for use as an **access point**
(tested) and as a **router** (not yet tested on hardware).

> **Status: experimental.** It runs on the author's unit as an access point.
> Read *Recovery* before you flash, and keep the official TP-Link firmware
> file at hand.

## Downloads (Releases)

Two bases x two roles:

| Base | Wi-Fi 5 GHz through the AP* | CPU |
|---|---|---|
| **NSS** (recommended): [kuncy7/openwrt-nss-edma](https://github.com/kuncy7/openwrt-nss-edma) `c3po-tag-8021q` + `patches/openwrt-nss-edma/` | **~930 Mbit/s** | ~10 % |
| Main: OpenWrt main + `patches/openwrt-main/` | ~360-400 Mbit/s | 100 % |

\* AP image, phone speedtest on a 1000/50 Mbit/s line, 5 GHz HE160 (stock: ~1 Gbit/s).

| Role | Network on first boot | Not included |
|---|---|---|
| **AP** (`*-ap-*`, tested) | both jacks bridged, address from your main router by DHCP (hostname `ArcherAirR5`), fallback `192.168.10.1/24` | firewall, DHCP/DNS server, odhcpd, PPP |
| **Router** (`*-router-*`, **not tested on hardware**) | OpenWrt defaults: WAN jack = `wan` (DHCP; PPPoE available), LAN jack + Wi-Fi = `192.168.1.1` with DHCP server, firewall4; NSS: PPPoE offload | - |

Wi-Fi is **off** on first boot in all images, as on every OpenWrt image.
Included everywhere: LuCI (also https), zram-swap, usteer, WireGuard (kmod,
tools, LuCI), iperf3, ethtool, ip-full, tcpdump-mini, htop, perf.

Router notes: if your modem also uses `192.168.1.0/24`, change the R5's LAN
address first (*Network -> Interfaces -> lan*). With NSS, keep *Software flow
offloading* off in the firewall settings (it disables the NSS acceleration).
256 MiB is enough by estimate (AP: ~40 MB free idle; router adds ~3-6 MB),
but this is unmeasured.

**Switching between AP and router images: flash without keeping settings**
(`sysupgrade -n`, or untick *Keep settings*). The configurations don't mix.

You can't install `kmod-*` packages from the OpenWrt feeds on these images:
the kernel is a custom build. Userspace packages are fine.

## Automatic builds

`.github/workflows/build.yml` builds all four images every Monday (and on demand: *Actions ->
Build Archer Air R5 images -> Run workflow*) from the current OpenWrt main and the current
kuncy7/openwrt-nss-edma branch, with `patches/` and `configs/` from this repository, and
publishes them as pre-releases tagged `<main|nss>-<ap|router>-<date>-<upstream>-<repo>`. A run
is skipped when nothing changed; the newest 4 automatic releases per image are kept. These
builds are not tested on hardware before they are published.

## Hardware

| | |
|---|---|
| SoC | Qualcomm IPQ5018 (2x Cortex-A53, 1.0 GHz) with the 2.4 GHz radio |
| 5 GHz | QCN6122 on userpd 2 (boot-args PCIe0 / PD 2 / reset GPIO 15), HE160 |
| RAM / flash | 256 MiB DDR3 / 128 MiB SPI-NAND, two rootfs slots (`tp_boot_idx`) |
| Ethernet | GMAC1 -> 2.5G HSGMII -> RTL8367S (DSA); jacks = switch ports 0 (`wan`) and 1 (`lan`) |
| LED | one bi-colour status LED: blue GPIO 22, red GPIO 11 |
| Buttons | reset GPIO 25, WPS GPIO 31 |

It is the Archer AX55 v1 / AX5x-256M design with two jacks.

## Install

1. Stock firmware (tested on 1.2.2): *Advanced -> System -> Firmware Update*,
   upload `openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1-squashfs-factory.bin`.
   The stock updater checks RSA only for its own "Cloud" images; this file
   uses the other, MD5-checked path (see `r5-analysis.md` §6).
2. Wait ~3 minutes.
   - **AP image:** plug the R5 into your main router (either jack). Find it in
     the router's client list (`ArcherAirR5`) and open its address, or connect
     a PC by cable, give it `192.168.10.2/24` and open http://192.168.10.1.
   - **Router image:** modem/uplink on the WAN jack, PC on the LAN jack (gets
     an address by DHCP), open http://192.168.1.1. Set up the WAN
     (DHCP or PPPoE) under *Network -> Interfaces -> wan*.
3. Set a root password, then *Network -> Wireless*: enable the radios, set
   country, SSID and key.
4. Later updates: *System -> Backup / Flash Firmware* with `…-sysupgrade.bin`
   of the same role (settings are kept). It writes the other slot; the
   running one stays as a fallback.

## Recovery (no UART)

- **Boot guard:** a boot counts as good once the R5 has a default route
  (DHCP from your router). After 3 boots without one in a row, the 4th
  switches to the other slot. So: power-cycle 4 times, ~1 minute apart.
- **Failsafe:** press Reset repeatedly from ~5 s to ~20 s after power-on; the
  LED blinks red fast; SSH to 192.168.1.1 on the `lan` jack (PC
  192.168.1.10/24). *Not yet confirmed on hardware:* in an early build the
  failsafe network did not answer; the images now wait for the `lan` port.
- **U-Boot web recovery** (always works): hold Reset while powering on until
  the LED is solid red, PC `192.168.0.10/24`, open http://192.168.0.1 and
  upload the **official** TP-Link firmware (RSA-checked: OpenWrt images are
  refused). Then install OpenWrt again from the stock UI.

## Known issues / don'ts

- On **upstream** stmmac (main image) do not set `pause` on the 2.5G trunk:
  unicast to and from the CPU then gets lost in the switch. The NSS tree
  needs it and is fine.
- `ath11k frame_mode=2` (Ethernet mode) hung the main image on boot.
- 256 MiB is tight: ~39 MB free idle with NSS, ~26 MB after load. ath11k's
  default DP rings alone would take ~77 MB (main image carries smaller rings).

## Repository

| Path | Content |
|---|---|
| `patches/openwrt-main/` | 5 commits for OpenWrt main (base commit in `BASE`) |
| `patches/openwrt-nss-edma/` | 2 commits for kuncy7/openwrt-nss-edma, also sent as [PR #99](https://github.com/kuncy7/openwrt-nss-edma/pull/99) |
| `port/clean/`, `port/nss/` | DTS, boot guard, AP first-boot defaults (`90-r5-ap-mode`), optional personal Wi-Fi defaults |
| `configs/` | package selection (`common-ap.config`, `nss.config`), used by CI |
| `port/ipq-wifi/` | board-2.bin files from the EU stock firmware |
| `r5-analysis.md` | stock firmware analysis: container, flash layout, DTS, update path, U-Boot, results |
| `notes/` | update-path and similar-device findings |
| `scripts/` | scripts used for the analysis, image building and device tests (device addresses replaced by placeholders) |

TP-Link firmware files and anything extracted from them are not included.

## Build

```sh
# main image
git clone https://github.com/openwrt/openwrt && cd openwrt
git checkout $(cat ../patches/openwrt-main/BASE) && git am ../patches/openwrt-main/*.patch
# NSS image
git clone -b c3po-tag-8021q https://github.com/kuncy7/openwrt-nss-edma && cd openwrt-nss-edma
git checkout $(cat ../patches/openwrt-nss-edma/BASE) && git am ../patches/openwrt-nss-edma/*.patch

./scripts/feeds update -a && ./scripts/feeds install -a
mkdir -p files/etc/uci-defaults && cp ../port/clean/90-r5-ap-mode files/etc/uci-defaults/
cat ../configs/common-ap.config > .config            # NSS: also ../configs/nss.config
# router instead: configs/common-router.config (NSS: + nss.config + nss-router.config), no files/ overlay
make defconfig && make -j$(nproc)
```

## Credits

OpenWrt; Stanislaw Pal (kuncy7) and contributors for the IPQ5018 NSS tree and
the Archer AX55 v1 / AX5x work this port builds on;
[robbins/tp-link-decrypt](https://github.com/robbins/tp-link-decrypt) for the
firmware decryption.

No warranty. Flashing third-party firmware may void your warranty.
