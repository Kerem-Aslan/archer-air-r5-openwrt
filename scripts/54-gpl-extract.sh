#!/bin/bash
cd ~/r5work/gpl
tar -xzf GPL_air_r5.tar.gz GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016 GPL_air_r5/Iplatform/build/product_configs/air_r5 2>/dev/null
U=GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
cat GPL_air_r5/Iplatform/build/product_configs/air_r5/uboot_config.mk GPL_air_r5/Iplatform/build/product_configs/air_r5/Readme.txt 2>/dev/null | head -40
grep -rln "tp_boot_idx\|up_file_via_httpd\|httpd" $U --include=*.c --include=*.h | head -20
