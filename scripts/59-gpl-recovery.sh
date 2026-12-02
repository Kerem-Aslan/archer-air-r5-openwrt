#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
grep -rn -A12 "int check_fw_gpio" $U/board $U/common 2>/dev/null | head -30
grep -rn -E "IPADDR|SERVERIP|ipaddr=|serverip=|192\.168\." $U/include/configs/ipq5018.h $U/lib/uip/*.c $U/net/net.c 2>/dev/null | head -12
grep -rn -E "FW_GPIO|RESET_GPIO|fw_gpio|CONFIG_.*GPIO.*RECOVER" $U/include/configs/ipq5018.h $U/board/qca/arm/ipq5018/*.c 2>/dev/null | head -10
