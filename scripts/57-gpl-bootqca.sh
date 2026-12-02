#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
F=$U/board/qca/arm/common/cmd_bootqca.c
grep -n -iE "tp_boot_idx|TP_BOOT_IDX|up_file_via_httpd|httpd|reset.*button|gpio|AUTHENTICATE|signedimg|unsignedimg|config_name|ubi part|ubi read|bootargs|ubi.mtd|root=|has_boot_alter|do_boot\(" $F | head -60
