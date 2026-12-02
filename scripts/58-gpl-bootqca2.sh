#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
F=$U/board/qca/arm/common/cmd_bootqca.c
grep -n -E "^static int do_boot|^int do_boot|^static int do_bootipq|do_boot_signedimg|do_boot_unsignedimg|QFPROM_IS_AUTHENTICATE|is_sec_boot|getenv\(\"tp_boot|TP_BOOT|httpd|up_file|reset_button|button" $F | head -40
echo ======; awk '/^static int do_bootipq|^int do_bootipq/,/^}/' $F | head -120
