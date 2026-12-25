# Archer Air R5 v1: which image, what it can't do, how to set it up

This guide picks the image for your situation, lists the limits of each one and
walks through the setup. Image files are on the
[Releases](https://github.com/Kerem-Aslan/archer-air-r5-openwrt/releases) page;
the [README](README.md) has the hardware details, install and recovery steps.

## 1. Pick an image

```mermaid
flowchart TD
    Q1{"Do you want a DPI bypass (blocked sites),<br/>DNS over HTTPS, ad blocking or graphs?"}
    Q1 -- no --> R["<b>nss-router</b>"]
    Q1 -- yes --> P["<b>nss-router-plus</b>"]
    R --> Q2{"Is there already a router<br/>in your network?"}
    P --> Q2
    Q2 -- "no, the R5 is the router" --> M["done: router mode"]
    Q2 -- "yes, the R5 sits behind it" --> A["<b>r5-mode ap</b><br/>(section 3)"]
```

| Your situation | Image | Mode |
|---|---|---|
| The R5 is your router (modem in bridge mode, DHCP or PPPoE) | `nss-router` | router (default) |
| Extend Wi-Fi / add a jack behind an existing modem or router | `nss-router` | `r5-mode ap` |
| Either of them, and your ISP blocks sites by DNS or DPI (TLS SNI), or you want DoH, ad blocking or graphs | `nss-router-plus` | either |

With everything off, `nss-router-plus` behaves like `nss-router`.

Both images use the NSS base (hardware offload, ~920 Mbit/s on 5 GHz). A plain
OpenWrt (non-NSS) port exists in `patches/openwrt-main/` for upstream work, but
no images are published for it: it is slower (~360-400 Mbit/s, CPU at 100 %),
and flashing it over an NSS image with *Keep settings* left the wired side
without network.

Every release carries both images. Each image is two files:

- `openwrt-r5-<image>-factory.bin`: the first install, from the TP-Link web UI.
- `openwrt-r5-<image>-sysupgrade.bin`: every later update, from OpenWrt
  (*System -> Backup / Flash Firmware*).

Example: `openwrt-r5-nss-router-factory.bin` first, later
`openwrt-r5-nss-router-sysupgrade.bin`.

## 2. Limits

### Both images

- **256 MiB RAM.** `nss-router-plus` with everything on has 41 MB (router) or
  51 MB (access point) available at the lowest during speed tests (measured). Don't plan on AdGuard Home, Pi-hole, Docker or other large
  services. Small packages are fine.
- **No `kmod-*` packages from the OpenWrt feeds.** The kernel is a custom
  build. Userspace packages (`apk add …` / LuCI *Software*) work. WireGuard and
  `kmod-tun` (which tailscale and OpenVPN need) are already in every image.
- **Wi-Fi is off after the first install**, as on every OpenWrt image.
- **Automatic (CI) releases are not tested on hardware** before they are
  published. Hand-built releases say "tested" in their title.
- **Install from the stock firmware with `factory.bin` only.** The TP-Link
  recovery page (U-Boot) accepts only official TP-Link files.
- **With NSS, leave *Software flow offloading* off.** It disables the NSS
  acceleration.
- **512 accelerated connections per IP version** (the NSS profile for 256 MB
  boards). Connections beyond that go through the CPU.

### Router mode

- **Not tested: PPPoE, a VLAN tag on the WAN, port forwarding from the
  internet, dynamic DNS and Wake-on-LAN.** The rest ran on the author's R5
  behind a modem.
- **If your modem also uses `192.168.1.0/24`,** change the R5's LAN address
  (*Network -> Interfaces -> lan*).
- **SQM only with the script `nss-edma.qos`.** The others (`piece_of_cake.qos`
  and so on) shape in the kernel, which accelerated traffic bypasses.

### Access point mode

- **No DHCP server and no firewall on the R5.** Your main router provides both.
  The R5 gets its own address from your router by DHCP, under the hostname
  `ArcherAirR5`. If no address comes, it falls back to `192.168.10.1`.
- **Device names in LuCI show up only as MAC/IP addresses.** The names live in
  your main router's DHCP table. To show names, add them to `/etc/ethers` on the
  R5 (`aa:bb:cc:dd:ee:ff  my-laptop`).
- **Both jacks are equal:** either one can go to your router.

### Router-plus

- **Only traffic that passes through the R5 is covered.** In access point mode
  that means devices on the R5's Wi-Fi or on its free jack, not devices
  connected straight to your modem. Section 4 lists what you can do for them.
- **Nothing is preset.** zapret needs a strategy for your ISP (found with
  `blockcheck`), and DoH needs a provider (section 3).
- **Clients with their own encrypted DNS skip the R5's DNS.** That covers
  Android *Private DNS*, iOS profiles, and browser *Secure DNS* set to a fixed
  provider. They still get zapret, just not the R5's DoH. That is fine as long
  as their own DNS is not the ISP's.
- **With one DoH provider there is no fallback.** If it is down, R5 clients lose
  DNS. Add a second one (section 3).
- **`wired 1` (access point only, default) stops the switch from bridging the
  two jacks itself.** Wired traffic then passes the CPU, where NSS still
  accelerates it. Set `wired 0` if you only need the bypass on Wi-Fi.

## 3. Setup

### Router

1. Install `…-factory.bin` from the TP-Link UI
   (*Advanced -> System -> Firmware Update*) and wait ~3 minutes.
2. Put your modem into bridge mode. Connect the modem to the **WAN** jack and
   your PC to the **LAN** jack, and open `https://192.168.1.1`.
3. *System -> Administration*: set a root password.
4. *Network -> Interfaces -> wan -> Edit*. DHCP is the default. For PPPoE,
   switch the protocol to *PPPoE* and enter the user name and password from
   your ISP. If the ISP needs a VLAN tag and the modem does not add it, set the
   device to `wan.<tag>`, for example `wan.35`.
5. *Network -> Wireless*: set country, SSID and key on both radios, then enable them.

### Access point

1. Install as above, connect your PC to the **LAN** jack and leave the WAN jack
   empty for now. Open `https://192.168.1.1`, set a root password and the Wi-Fi
   (*Network -> Wireless*).
2. `ssh root@192.168.1.1`, then `r5-mode ap` and `reboot`.
3. Connect either jack of the R5 to your router. Find `ArcherAirR5` in your
   router's client list and open that address in a browser.
4. In your router, **reserve the R5's address** (static DHCP lease). You need
   this if other devices will use the R5 as their DNS server (section 4).

`r5-mode` alone shows the mode, `r5-mode router` goes back. Each mode keeps its
own network settings, and an update keeps the mode.

### Router extras

Everything below is installed but off:

- **SQM (lower ping while the line is busy):** *Network -> SQM QoS*. Interface
  `wan` (not `pppoe-wan`), queue setup script `nss-edma.qos`, download and
  upload at about 95 % of your line speed in kbit/s. From the command line, for
  a 100/20 Mbit/s line:

  ```sh
  uci set sqm.wan=queue
  uci set sqm.wan.interface=wan
  uci set sqm.wan.script=nss-edma.qos
  uci set sqm.wan.download=95000
  uci set sqm.wan.upload=19000
  uci set sqm.wan.enabled=1
  uci commit sqm && /etc/init.d/sqm restart
  ```

- **UPnP (games, consoles and torrent clients open their own ports):**
  *Services -> UPnP IGD & PCP*. Any device in your network can then open ports.
- **Dynamic DNS (a fixed name for a changing address):** *Services -> Dynamic
  DNS*. Some providers need an extra package, such as `ddns-scripts-cloudflare`.
- **Wake-on-LAN (start a PC from LuCI):** *Services -> Wake on LAN*.

UPnP and dynamic DNS need a public IPv4 address on the R5. If the address on
`wan` starts with `100.64`-`100.127`, your ISP uses CGNAT and neither makes you
reachable over IPv4.

SQM at 200/20 Mbit/s on the R5 gave 189/13 Mbit/s, and the latency during a
download fell from 13.5 to 7.6 ms.

### Turn on zapret

1. Find a strategy that works with your ISP (takes a few minutes):

   ```sh
   cd /opt/zapret && FWTYPE=nftables ./blockcheck.sh
   ```

   Enter a site that your ISP blocks. At the end the script lists the
   strategies that work, such as
   `--dpi-desync=multisplit --dpi-desync-split-pos=2`. Prefer one without
   `fake`.
2. Put it into `/etc/config/zapret-ap` and switch zapret on. The file has
   commented examples; from the command line:

   ```sh
   S='--dpi-desync=multisplit --dpi-desync-split-pos=2'      # your strategy
   uci add_list zapret-ap.main.opt="--filter-tcp=80 <HOSTLIST> $S --new"
   uci add_list zapret-ap.main.opt="--filter-tcp=443 <HOSTLIST> $S"
   uci set zapret-ap.main.enabled=1
   uci commit zapret-ap
   /etc/init.d/zapret-ap restart
   # access point: reboot once instead, so that wired clients are covered too (wired '1')
   ```

   Later strategy changes only need `/etc/init.d/zapret-ap restart`.

- `option hostlist_mode 'auto'` (default): the strategy applies only to the
  domains in `/etc/zapret-ap/hosts-user.txt` (one per line) and to the domains
  that zapret detects as blocked. The first visit to a newly blocked site
  fails, and a reload works.
- `'all'`: every connection gets the strategy, so blocked sites open on the
  first try. Sites that break go into `/etc/zapret-ap/hosts-exclude.txt`.
- `option wired '0'` (access point): Wi-Fi clients only, and the switch keeps forwarding
  between the two jacks by itself.

### Turn on DoH

1. Pick a provider. Which one is fastest depends on your ISP's routing, so
   measure from the R5:

   ```sh
   for u in cloudflare-dns.com dns.google dns.nextdns.io unfiltered.adguard-dns.com dns.quad9.net; do
     printf '%-28s ' $u
     curl -s -o /dev/null -o /dev/null -w '%{time_starttransfer}\n' \
       "https://$u/dns-query?dns=AAABAAABAAAAAAAAB2V4YW1wbGUDY29tAAABAAE" \
       "https://$u/dns-query?dns=AAABAAABAAAAAAAAB2V4YW1wbGUDY29tAAABAAE" \
       -H 'accept: application/dns-message' | tail -1
   done
   ```

   Each line shows the time in seconds for a query over an already open
   connection, which is how the proxy works (e.g. `0.021` = 21 ms).
2. Add it in LuCI (*Services -> HTTPS DNS Proxy*, keep listen port `5053` and
   the listen address empty, which means all addresses), or on the command
   line, for example NextDNS without an account:

   ```sh
   uci add https-dns-proxy https-dns-proxy
   uci set https-dns-proxy.@https-dns-proxy[-1].resolver_url='https://dns.nextdns.io'
   uci set https-dns-proxy.@https-dns-proxy[-1].bootstrap_dns='45.90.28.0,45.90.30.0,2a07:a8c0::,2a07:a8c1::'
   uci set https-dns-proxy.@https-dns-proxy[-1].listen_port='5053'
   uci commit https-dns-proxy && /etc/init.d/https-dns-proxy restart
   ```

3. Optional: add a second provider the same way with `listen_port` `5054`. DNS
   then keeps working when one of them is down. Both are used in normal
   operation too, so if you picked the first one for its filtering, pick a
   second one with the same filtering.
4. Hand the clients' DNS to it:

   ```sh
   uci set ap-doh.main.enabled=1 && uci commit ap-doh && /etc/init.d/ap-doh restart
   ```

A DNS cache sits in front of the providers (`option cache '1'` in
`/etc/config/ap-doh`): a name that any client has asked for before is answered
from the R5, in about 4 ms instead of 56 ms in our test. It is a separate
`dnsmasq` for DNS only. In router mode, names of your own devices (`my-pc.lan`)
still come from the regular `dnsmasq`.

### Block ads and trackers

Needs DoH as above. The DNS cache can block the domains of a list, for every
client that uses the R5's DNS. No list is preset. Measured on the R5:

| List (dnsmasq format) | Domains | RAM |
|---|---|---|
| [oisd small](https://oisd.nl) | 70,000 | 6 MB |
| [hagezi light](https://github.com/hagezi/dns-blocklists) | 104,000 | 9 MB |
| hagezi normal (`multi.txt`) | 198,000 | 16 MB |
| hagezi pro (`pro.txt`) | 241,000 | 19 MB |

```sh
uci add_list ap-doh.main.blocklist='https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/dnsmasq/light.txt'
uci commit ap-doh && /etc/init.d/ap-doh restart
logread -e ap-doh-blocklist       # "block list updated: ... domains"
```

The list is fetched again every Monday at 4 am. If a download fails, the old
one stays. If a site breaks, put its domain into `/etc/ap-doh/allow.txt` and run
`/usr/sbin/ap-doh-blocklist`. To turn blocking off:
`uci delete ap-doh.main.blocklist; uci commit ap-doh; /etc/init.d/ap-doh-cache restart`.

Not blocked: ads that come from the same domain as the content, such as
YouTube's, and clients that use their own encrypted DNS.

### Check

From an SSH session (`ssh root@<R5 address>`):

```sh
/etc/init.d/zapret-ap status                       # running
nft list tables                                    # zapret_ap (inet: router, bridge: access point), bridge and inet ap_doh
/etc/init.d/ap-doh-cache status                    # running
cat /proc/sys/net/ecm/ecm_classifier_default/accel_delay_pkts   # 12
nslookup -port=5053 example.com 127.0.0.1          # answer from the DoH proxy
logread -e zapret-ap -e ap-doh                     # what they did, and why not
```

Then open a blocked site on a phone that is connected to the R5's Wi-Fi.

## 4. Access point: devices that are not connected to the R5

You have two options. The first is the easiest:

1. **Move them to the R5's Wi-Fi.** They then get everything: zapret, DoH and IPv6.
2. **DNS only, for the whole network:** in your main router's DHCP settings,
   set the DNS server to the R5's (reserved) address. Every device then gets
   the R5's DoH answers, which removes DNS-based blocking. Sites blocked by
   DPI (SNI) stay blocked for these devices.
   - **Secondary DNS:** if you want a fallback for when the R5 is off, use a
     public resolver such as `1.1.1.1`, **never the ISP's DNS or the router
     itself**. Clients also ask the secondary at random, so a poisoned
     secondary makes blocked sites fail now and then.
   - **IPv6:** your router may also announce the ISP's IPv6 DNS servers.
     Devices that use those skip the R5. Turn off that announcement in the
     router's IPv6 LAN settings if it offers the option.
   - **The R5's own DNS:** keep its own lookups away from itself, so that NTP
     and package updates keep working:
     `uci set network.lan.peerdns=0; uci add_list network.lan.dns=<router address>; uci commit network`
     (takes effect after the next restart).

## 5. Optional settings

| What | How | Cost |
|---|---|---|
| Band steering (move clients from 2.4 to 5 GHz without dropping them) | On each `wifi-iface` in `/etc/config/wireless`: `option ieee80211k '1'` and `option bss_transition '1'`, then `wifi reload`. usteer is preinstalled. | None. Needs the full hostapd (`wpad-mbedtls`), which every image ships. With `wpad-basic` the interface would not come up. |
| Graphs (router-plus) of memory, CPU, traffic, Wi-Fi signal and temperature | `uci set luci_statistics.collectd.autostart=1; uci commit luci_statistics; for s in luci_statistics collectd; do /etc/init.d/$s enable; done; /etc/init.d/luci_statistics start`, then *Statistics* in LuCI. *Statistics -> Setup* chooses what is recorded. For traffic, pick `lan` and `wan`: accelerated traffic does not show up on `br-lan`. | 3.5 MB (measured with Wi-Fi and temperature on). The history is in RAM and starts over after a reboot. |
| Bridge STP | Leave it off on an access point; `r5-mode ap` does that (*Network -> Interfaces -> Devices -> br-lan*) | With STP on, every Wi-Fi restart blocks the port for 16 s. |

## 6. Updating

- Use `openwrt-r5-<image>-sysupgrade.bin` with *Keep settings* on. You can switch
  between `nss-router` and `nss-router-plus` this way too.
- From the former `nss-ap` and `nss-zapret`: the same, the R5 stays an access point.
  `/etc/config/*` is kept, so your Wi-Fi, zapret and DoH settings survive.
- Files you added outside `/etc/config` survive only if they are listed in
  `/etc/sysupgrade.conf`.
- A package's settings file that you never changed is replaced by the new
  image's version. If you filled `/etc/zapret-ap/hosts-user.txt`, it counts
  as changed and is kept; to be safe, list it in `/etc/sysupgrade.conf`.
- The update goes to the other flash slot, and the running one stays as a
  fallback. If the new image doesn't come up, see *Recovery* in the README
  (power-cycle 4 times).
