#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
sed -n 886,917p $U/board/qca/arm/common/cmd_bootqca.c
grep -rn -E "CONFIG_(WPS|RESET|LED|WIFI|FW)[A-Z_]*GPIO" $U/include/configs/ipq5018.h | head -12
grep -n -B2 -A3 "dhcpd\|DHCPD" $U/lib/uip/httpd.c | head -20
