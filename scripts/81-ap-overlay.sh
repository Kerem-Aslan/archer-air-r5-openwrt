#!/bin/bash
# Personal-build overlay: on first boot put every switch port (incl. "wan") into br-lan,
# so either physical jack reaches 192.168.1.1 while the jack mapping is unknown.
set -e
D=~/openwrt/files/etc/uci-defaults; mkdir -p $D
cat > $D/90-r5-all-ports-lan <<'UCI'
#!/bin/sh
# Archer Air R5 test build: bridge all switch ports (AP-friendly, jack mapping unknown)
. /lib/functions.sh
[ "$(board_name)" = "tplink,archer-air-r5-v1" ] || exit 0
brsec=""
find_br() { [ "$(uci -q get network.$1.name)" = "br-lan" ] && brsec="$1"; }
config_load network
config_foreach find_br device
[ -n "$brsec" ] || exit 0
uci -q del_list network.$brsec.ports='wan'
uci add_list network.$brsec.ports='wan'
uci -q delete network.wan
uci -q delete network.wan6
uci commit network
exit 0
UCI
chmod 0755 $D/90-r5-all-ports-lan
sh -n $D/90-r5-all-ports-lan && echo "overlay ok"; ls -la $D
