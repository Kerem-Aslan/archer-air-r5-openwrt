#!/bin/bash
# Overlay for build #3 (test build only): LAN 192.168.10.1, all ports bridged, Wi-Fi auto-on, web diag page
set -e
F=~/openwrt/files; mkdir -p $F/etc/uci-defaults $F/etc/init.d $F/usr/sbin
cat > $F/etc/uci-defaults/90-r5-all-ports-lan <<'UCI'
#!/bin/sh
# Archer Air R5 test build: bridge all switch ports, LAN 192.168.10.1 (modem uses 192.168.1.1)
. /lib/functions.sh
[ "$(board_name)" = "tplink,archer-air-r5-v1" ] || exit 0
brsec=""
find_br() { [ "$(uci -q get network.$1.name)" = "br-lan" ] && brsec="$1"; }
config_load network
config_foreach find_br device
[ -n "$brsec" ] && { uci -q del_list network.$brsec.ports='wan'; uci add_list network.$brsec.ports='wan'; }
uci -q delete network.wan
uci -q delete network.wan6
uci set network.lan.ipaddr='192.168.10.1'
uci commit network
/etc/init.d/r5diag enable
exit 0
UCI
cat > $F/etc/init.d/r5diag <<'INIT'
#!/bin/sh /etc/rc.common
# Archer Air R5 test build: enable Wi-Fi once radios appear, publish diagnostics at http://192.168.10.1/r5-diag.txt
START=99
start() { /usr/sbin/r5-diag >/dev/null 2>&1 & }
INIT
cat > $F/usr/sbin/r5-diag <<'DIAG'
#!/bin/sh
OUT=/www/r5-diag.txt
dump() {
	{
	echo "=== $(date) uptime: $(cat /proc/uptime)"
	echo "--- free"; free
	echo "--- meminfo"; grep -E "MemTotal|MemFree|MemAvailable|Slab|CmaFree" /proc/meminfo
	echo "--- cmdline"; cat /proc/cmdline
	echo "--- mtd"; cat /proc/mtd
	echo "--- ip link"; ip -br link
	echo "--- ip addr"; ip -br addr
	echo "--- bridge"; bridge link 2>/dev/null
	echo "--- iw dev"; iw dev 2>/dev/null
	echo "--- wireless"; uci -q show wireless | grep -vE "\.key="
	echo "--- dmesg"; dmesg
	echo "--- logread (tail)"; logread 2>/dev/null | tail -150
	} > $OUT.tmp 2>&1; mv $OUT.tmp $OUT
}
wifi_on() {
	[ -f /etc/r5-wifi-done ] && return 0
	uci -q show wireless | grep -q "=wifi-device" || return 1
	for r in $(uci -q show wireless | sed -n "s/^wireless\.\([^.=]*\)=wifi-device$/\1/p"); do
		uci set wireless.$r.disabled='0'; uci set wireless.$r.country='TR'
	done
	for i in $(uci -q show wireless | sed -n "s/^wireless\.\([^.=]*\)=wifi-iface$/\1/p"); do
		uci set wireless.$i.ssid='R5-OpenWrt-Test'; uci set wireless.$i.encryption='psk2'
		uci set wireless.$i.key='CHANGE_ME'; uci set wireless.$i.network='lan'; uci set wireless.$i.mode='ap'
	done
	uci commit wireless; touch /etc/r5-wifi-done; wifi reload
}
n=0
while :; do
	[ $n -lt 40 ] && { wifi_on; }
	dump; n=$((n+1)); sleep 30
done
DIAG
chmod 0755 $F/etc/uci-defaults/90-r5-all-ports-lan $F/etc/init.d/r5diag $F/usr/sbin/r5-diag
for s in $F/etc/uci-defaults/90-r5-all-ports-lan $F/etc/init.d/r5diag $F/usr/sbin/r5-diag; do sh -n $s && echo "ok $s"; done
grep -c "CHANGE_ME" $F/usr/sbin/r5-diag
