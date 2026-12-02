#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
grep -rIl -iE "air_r5|AIR_R5" www usr/lib/lua 2>/dev/null | head
grep -rIoh -iE "\"?(lan_?port(s|_num)?|wan_?port(s|_num)?|port_?num|eth_?num)\"?\s*[:=]\s*[\"']?[0-9a-z ]{1,12}" usr/lib/lua www 2>/dev/null | sort | uniq -c | sort -rn | head -20
echo "### hotplug switch_lut"; sed -n 1,35p etc/hotplug.d/iface/08-switch_lut
echo "### 1.1.6 vs 1.2.2 profile size"; ls -la etc/partition_config/profile ~/r5work/extracted/v1.1.6/rootfs/etc/partition_config/profile
