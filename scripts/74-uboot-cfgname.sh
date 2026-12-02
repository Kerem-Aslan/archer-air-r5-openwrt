#!/bin/bash
D=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016/arch/arm/dts
grep -H -E "config_name|machid" $D/ipq5018-mp03.3*.dts $D/ipq5018-db-mp03.3*.dts 2>/dev/null
grep -rn "dtb-\$(CONFIG_ARCH_IPQ5018)\|ipq5018-mp03.3" $D/Makefile | head
