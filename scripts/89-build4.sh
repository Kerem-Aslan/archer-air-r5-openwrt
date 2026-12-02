#!/bin/bash
# Build #4: R5 in uboot-envtools (fw_env.config for tp_boot_idx) + AP-mode first-boot config
set -e
cd ~/openwrt
python3 -I /mnt/d/archer-r5-openwrt/scripts/patch_envtools.py package/boot/uboot-tools/uboot-envtools/files/qualcommax_ipq50xx
sh -n package/boot/uboot-tools/uboot-envtools/files/qualcommax_ipq50xx && echo "envtools syntax ok"

# AP-mode first boot (personal test overlay)
cat > files/etc/uci-defaults/90-r5-all-ports-lan <<'UCI'
#!/bin/sh
# Archer Air R5 test build, access-point mode:
#  - every switch port (incl. "wan") + Wi-Fi in br-lan
#  - LAN address from the main router via DHCP (hostname ArcherAirR5)
#  - fallback static 192.168.10.1/24 on the same bridge (direct cable access)
#  - no DHCP server, no IPv6 RA/DHCPv6 server (must not disturb the home network)
. /lib/functions.sh
[ "$(board_name)" = "tplink,archer-air-r5-v1" ] || exit 0
brsec=""
find_br() { [ "$(uci -q get network.$1.name)" = "br-lan" ] && brsec="$1"; }
config_load network
config_foreach find_br device
[ -n "$brsec" ] && { uci -q del_list network.$brsec.ports='wan'; uci add_list network.$brsec.ports='wan'; }
uci -q delete network.wan
uci -q delete network.wan6
uci -q delete network.lan.ipaddr
uci -q delete network.lan.netmask
uci -q delete network.lan.ip6assign
uci set network.lan.proto='dhcp'
uci set network.lan.hostname='ArcherAirR5'
uci set network.lan6='interface'
uci set network.lan6.device='br-lan'
uci set network.lan6.proto='dhcpv6'
uci set network.lan6.reqprefix='no'
uci set network.lan_fallback='interface'
uci set network.lan_fallback.device='br-lan'
uci set network.lan_fallback.proto='static'
uci set network.lan_fallback.ipaddr='192.168.10.1/24'
uci commit network
uci set dhcp.lan.ignore='1'
uci set dhcp.lan.ra='disabled'
uci set dhcp.lan.dhcpv6='disabled'
uci set dhcp.lan.ndp='disabled'
uci commit dhcp
uci set system.@system[0].hostname='ArcherAirR5'
uci commit system
for z in $(uci -q show firewall | sed -n "s/^firewall\.\([^.=]*\)\.name='lan'$/\1/p"); do
	uci -q del_list firewall.$z.network='lan_fallback'; uci add_list firewall.$z.network='lan_fallback'
	uci -q del_list firewall.$z.network='lan6'; uci add_list firewall.$z.network='lan6'
done
uci commit firewall
/etc/init.d/r5diag enable
exit 0
UCI
sh -n files/etc/uci-defaults/90-r5-all-ports-lan && echo "overlay syntax ok"
git add -f files && git add -A package/boot
git -c user.name=r5-port -c user.email=r5-port@localhost commit -q -m "r5: uboot-envtools entry, AP-mode test overlay" && git format-patch -1 -o /mnt/d/archer-r5-openwrt/port/ >/dev/null
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 >> ~/r5work/build4.log 2>&1 && echo BUILD4_OK || { echo BUILD4_FAIL; tail -30 ~/r5work/build4.log; exit 1; }
O=bin/targets/qualcommax/ipq50xx; P=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build4 && cp -f $O/$P-* /mnt/d/archer-r5-openwrt/images/openwrt-build4/
cd ~/r5work && rm -rf v4 && mkdir v4 && cd v4 && tar -xf ~/openwrt/$O/$P-squashfs-sysupgrade.bin && unsquashfs -q -d rfs $(find . -name root) >/dev/null 2>&1
grep -l "archer-air-r5" rfs/etc/uci-defaults/* ; grep -c "proto='dhcp'" rfs/etc/uci-defaults/90-r5-all-ports-lan; ls rfs/etc/init.d/r5diag
sha256sum ~/openwrt/$O/$P-squashfs-sysupgrade.bin
