# OpenWrt for the TP-Link Archer Air R5 v1

OpenWrt port for the **TP-Link Archer Air R5 v1 (EU)** (IPQ5018, QCN6122,
RTL8367S, 256 MiB RAM, 128 MiB SPI-NAND). It installs **from the stock web
UI, without opening the case or UART**. The images work as a **router** and,
after one command, as an **access point** behind another router. Both were
tested on the author's unit; PPPoE was not.

> **Status: experimental.** The author's unit runs as an access point.
> Read *Recovery* before you flash, and keep the official TP-Link firmware
> file at hand.

**Not sure which image you need, or how to set it up? See [GUIDE.md](GUIDE.md)**
(image choice, limits, setup).

## Downloads (Releases)

Every release carries two images, both on the NSS base:
[kuncy7/openwrt-nss-edma](https://github.com/kuncy7/openwrt-nss-edma)
`c3po-tag-8021q` + `patches/openwrt-nss-edma/`.

| Image | Content |
|---|---|
| **`nss-router`** | OpenWrt defaults: WAN jack = `wan` (DHCP; PPPoE available), LAN jack + Wi-Fi = `192.168.1.1` with DHCP server and firewall. Plus SQM for the NSS, UPnP, dynamic DNS and Wake-on-LAN, off until configured. |
| **`nss-router-plus`** | the same, plus zapret (DPI bypass), DNS over HTTPS, a DNS cache, ad blocking and graphs, **installed but off** until you set them up, see [below](#router-plus) |

Files: `openwrt-r5-<image>-factory.bin` for the first install from the stock
web UI, `openwrt-r5-<image>-sysupgrade.bin` for updates.

**Access point:** `r5-mode ap`, then `reboot`. Both jacks and the Wi-Fi are then
one bridge, the address comes from your main router by DHCP (hostname
`ArcherAirR5`, fallback `192.168.10.1/24`), and the DHCP server and the firewall
are off. `r5-mode router` goes back.

**Coming from `nss-ap` or `nss-zapret`:** those images are gone. Update with
`nss-router` or `nss-router-plus` and keep the settings: the R5 stays an access
point.

Measured on the R5 with `nss-router-plus`, zapret, DoH, ad blocking (104,000
domains) and graphs on, 1000/50 Mbit/s line, 2026-12-25:

| | Download | Lowest available RAM |
|---|---|---|
| Router, wired | 894-943 Mbit/s, CPU 1-12 % | 41 MB |
| Router, 5 GHz (160 MHz) | 921-924 Mbit/s | not measured |
| Access point, wired | 907 Mbit/s | 51 MB |

`nss-router` is the same build without the plus packages; it was not run
separately. The R5 got its WAN address by DHCP from a modem in router mode. Not tested:
PPPoE, VLAN tags on the WAN, port forwarding from the internet, dynamic DNS,
Wake-on-LAN, 802.11s mesh. UPnP answered, but opens no ports without a public
WAN address.

Wi-Fi is **off** on first boot, as on every OpenWrt image. Included in both:
LuCI (also https), zram-swap, usteer, WireGuard (kmod, tools, LuCI), `kmod-tun`
(for VPN packages such as tailscale), iperf3, ethtool, ip-full, tcpdump-mini,
htop, 802.11s mesh offload. The R5 has no USB port, so the USB and ext4 drivers
of the target are left out.

SQM: LuCI *Network -> SQM QoS*, interface `wan`, script `nss-edma.qos`. The
stock scripts shape in the kernel, which accelerated traffic bypasses.

Both images use the full hostapd (`wpad-mbedtls`), so 802.11k/v work: for
usteer band steering set `option ieee80211k '1'` and `option bss_transition '1'`
on the `wifi-iface` sections (wpad-basic would refuse `bss_transition` and the
interface would not come up).

**Plain OpenWrt (no NSS):** `patches/openwrt-main/` keeps the port for
OpenWrt main, as the basis for upstream submission, but no images are
published for it. 5 GHz only reaches ~360-400 Mbit/s there with the CPU at
100 %, and a main image flashed over an NSS image with *Keep settings* came up
with the wired side cut off from the CPU (only Wi-Fi reached it). Build it
yourself (see *Build*) and install it without keeping settings.

Router notes: if your modem also uses `192.168.1.0/24`, change the R5's LAN
address first (*Network -> Interfaces -> lan*). With NSS, keep *Software flow
offloading* off in the firewall settings (it disables the NSS acceleration).

You can't install `kmod-*` packages from the OpenWrt feeds on these images:
the kernel is a custom build. Userspace packages are fine.

## Router-plus

For networks where the ISP blocks sites by DNS and by DPI (TLS SNI), or if you
want DNS over HTTPS and ad blocking for every device. It works for every client
of the R5, Wi-Fi and wired, as a router and as an access point, without
anything installed on the clients.

**Everything is installed but off, with nothing preset:** the zapret strategy
depends on your ISP, and the DoH provider and the block list are your choice.
Setup steps: [GUIDE.md](GUIDE.md#turn-on-zapret).

- **zapret** ([bol-van/zapret](https://github.com/bol-van/zapret), `nfqws`): the
  first packets of each connection to ports 80/443 (TCP) and 443 (UDP) go
  through `nfqws` (router: behind the NAT on the WAN device; access point:
  nftables `bridge` table + `nf_conntrack_bridge`). With NSS,
  ECM waits 12 packets before it offloads a flow, so `nfqws` sees the TLS
  ClientHello; after that the flow is accelerated as usual (~930 Mbit/s on
  Wi-Fi measured with zapret running).
  - Strategy: `cd /opt/zapret && FWTYPE=nftables ./blockcheck.sh` finds one
    for your ISP; it goes into `/etc/config/zapret-ap` (`list opt`, examples
    in the file).
  - `hostlist_mode auto` (default): only `hosts-user.txt` and domains `nfqws`
    finds blocked by itself; the first visit of a new blocked site fails and a
    reload works. `all` applies it to every connection (exceptions go to
    `/etc/zapret-ap/hosts-exclude.txt`).
  - `wired 1` (access point only; default, used once zapret is on): the switch stops bridging the
    two jacks by itself, so wired clients pass the CPU too (kernel patch
    `port/zapret/kernel/`, `rtl8365mb bridge_offload=0`). `0`: Wi-Fi only.
    Changing it needs a reboot.
- **DoH**: `https-dns-proxy` (LuCI: *Services -> HTTPS DNS Proxy*) plus
  `ap-doh`, which hands plain DNS (port 53) from the clients to it, whatever
  server they ask. No resolver is preset; which one is fastest depends on the
  ISP ([GUIDE.md](GUIDE.md#turn-on-doh)). Clients with their own encrypted DNS
  (Android Private DNS, browser DoH) keep using it. If the proxy is not
  running, DNS works as before. A DNS cache (a small
  `dnsmasq`, DNS only) answers repeated names from the R5 and falls back to a
  second provider if you add one. It can also block ads and trackers with a
  list you choose ([GUIDE.md](GUIDE.md#block-ads-and-trackers)).
- **Graphs:** `luci-app-statistics` ([GUIDE.md](GUIDE.md#5-optional-settings)).

## Automatic builds

`.github/workflows/build.yml` builds the two NSS images every Monday (and on demand:
*Actions -> Build Archer Air R5 images -> Run workflow*) from the current
kuncy7/openwrt-nss-edma branch, with `patches/openwrt-nss-edma/` and `configs/` from this
repository, and publishes them together as **one** pre-release, tagged
`r5-<date>-n<nss>-r<repo>`. Each image is a pair of assets: `openwrt-r5-<image>-factory.bin`
(first install from the stock web UI) and `openwrt-r5-<image>-sysupgrade.bin` (updates), with
`<image>` one of `nss-router`, `nss-router-plus`. A run is skipped when nothing changed;
the newest 4 automatic releases are kept. Automatic builds are not tested on hardware before
they are published; a release whose images were tested on the author's unit afterwards says
so in its title and notes.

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
   upload `openwrt-r5-<image>-factory.bin` (e.g. `openwrt-r5-nss-router-factory.bin`; a local
   build names it `openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1-squashfs-factory.bin`).
   The stock updater checks RSA only for its own "Cloud" images; this file
   uses the other, MD5-checked path (see `r5-analysis.md` §6).
2. Wait ~3 minutes. Modem/uplink on the WAN jack, PC on the LAN jack (gets an
   address by DHCP), open http://192.168.1.1. Set up the WAN (DHCP or PPPoE)
   under *Network -> Interfaces -> wan*, or make the R5 an access point:
   `ssh root@192.168.1.1`, `r5-mode ap`, `reboot`, and find `ArcherAirR5` in
   your router's client list.
3. Set a root password, then *Network -> Wireless*: enable the radios, set
   country, SSID and key.
4. Later updates: *System -> Backup / Flash Firmware* with `…-sysupgrade.bin`
   (settings are kept). It writes the other slot; the
   running one stays as a fallback.

## Recovery (no UART)

- **Boot guard:** a boot counts as good once the R5 has a default route
  (DHCP from your router) or a neighbour on the network (a client talking to
  it). After 3 unfinished boots in a row, the 4th switches to the other slot.
  So: power-cycle 4 times, ~1 minute apart.
  If the U-Boot environment has a bad CRC (seen on some TP-Link units, not on
  the tested R5) the guard does nothing; `logread | grep r5-bootok` says so.
- **Failsafe:** press Reset repeatedly from ~5 s to ~20 s after power-on; the
  LED blinks red fast; SSH to 192.168.1.1 on the `lan` jack (PC
  192.168.1.10/24). *Not yet confirmed on hardware:* in an early build the
  failsafe network did not answer; the images now wait for the `lan` port.
- **U-Boot web recovery** (always works): hold Reset while powering on until
  the LED is solid red, PC `192.168.0.10/24`, open http://192.168.0.1 and
  upload the **official** TP-Link firmware (RSA-checked: OpenWrt images are
  refused). Then install OpenWrt again from the stock UI.

## Known issues / don'ts

- On **upstream** stmmac (`patches/openwrt-main/`, no published images) do not set `pause` on the 2.5G trunk:
  unicast to and from the CPU then gets lost in the switch. The NSS tree
  needs it and is fine.
- `ath11k frame_mode=2` (Ethernet mode) hung the upstream (main) build on boot.
- Don't flash a main (non-NSS) build over an NSS image with *Keep settings*:
  on 2026-12-02 it came up with the wired side cut off from the CPU, reachable
  only over Wi-Fi.
- 256 MiB is limited: 41-51 MB available at the lowest during speed tests
  with everything on (see *Downloads*). ath11k's NSS profile for 256 MB boards
  (`CONFIG_ATH11K_NSS_MEM_PROFILE_256M`) accounts for about 15 MB of that. ath11k's default DP
  rings alone would take ~77 MB (the main patches carry smaller rings).
- Speed tests could exhaust RAM with kernel network buffers; the OOM killer
  then took `hostapd` and `netifd` (Wi-Fi drops, network restart). zram does
  not help (it only compresses user memory). The images set
  `vm.watermark_boost_factor=0`, `vm.min_free_kbytes=8192` and, in access point
  mode, `pfifo_fast` instead of `fq_codel` and a 2048-packet backlog
  (`/etc/sysctl.d/95-r5-lowmem.conf`, `96-r5-ap.conf`).
- Leave bridge STP off on an access point (`r5-mode ap` does): with STP every Wi-Fi restart blocks that
  port for 16 s.

## Repository

| Path | Content |
|---|---|
| `GUIDE.md` | which image for which situation, limits, setup and optional settings |
| `patches/openwrt-main/` | 5 commits for OpenWrt main (base commit in `BASE`) |
| `patches/openwrt-nss-edma/` | boot guard commit for kuncy7/openwrt-nss-edma (the device support itself was merged there via [PR #99](https://github.com/kuncy7/openwrt-nss-edma/pull/99)) |
| `port/clean/`, `port/nss/` | DTS, boot guard |
| `port/files/` | files added to the images: `r5-mode`, low-memory sysctls, graphs off by default |
| `port/zapret/`, `port/ap-doh/` | OpenWrt packages `zapret-ap` and `ap-doh`, and the rtl8365mb `bridge_offload` kernel patch |
| `configs/` | package selection per image (`common-router`, `nss`, `nss-router`, `plus`), used by CI |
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
cp -r ../port/files/router files
# main image:       common-router.config only
# nss-router:       as below
# nss-router-plus:  also ../configs/plus.config, port/files/router-plus/ into files/,
#   port/zapret -> package/zapret-ap (Makefile, files), port/ap-doh -> package/ap-doh,
#   port/zapret/kernel/*.patch -> target/linux/qualcommax/patches-6.18/
cat ../configs/{common-router,nss,nss-router}.config > .config
make defconfig && make -j$(nproc)
# switching between the images in one tree: delete build_dir/target-*/linux-* first,
# or modules of the other kernel configuration end up in the image and crash it
```

## Credits

OpenWrt; Stanislaw Pal (kuncy7) and contributors for the IPQ5018 NSS tree and
the Archer AX55 v1 / AX5x work this port builds on;
[robbins/tp-link-decrypt](https://github.com/robbins/tp-link-decrypt) for the
firmware decryption.

No warranty. Flashing third-party firmware may void your warranty.
