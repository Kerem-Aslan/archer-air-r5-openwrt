#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
grep -n -iE "hostname|Air_R5|product|profile|eth0|eth1|CPU_PORTS=|WAN_PORT|LAN_PORT|port_num|ssdk_sh|switch_type|8221" lib/switch/core_phy.sh lib/switch/config.sh | head -50
sed -n 1,40p lib/switch/config.sh
