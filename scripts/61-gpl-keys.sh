#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
grep -rn -E "define CONFIG_(RESET|WPS|WIFI|LED)_KEY" $U/include $U/board 2>/dev/null | head
grep -rn "dhcpd_start\|dhcpd_init\|DHCPD_" $U/lib/uip/httpd.c $U/net/*.c $U/common/cmd_net.c 2>/dev/null | head -5
