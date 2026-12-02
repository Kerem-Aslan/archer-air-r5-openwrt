#!/bin/bash
cd ~/r5work/gpl/GPL_air_r5
grep -rn "RESET_KEY\|DHCPD_DNS" QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016 Iplatform/build/product_configs/air_r5 2>/dev/null | grep -v "cmd_bootqca.c" | head
