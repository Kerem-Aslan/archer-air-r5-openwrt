#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
ls $U/lib/nvrammanager/
grep -n -iE "fw-type|Cloud|md5Key|salt|0x7a, *0x2b|handle_fw|flag|rsa|soft_?ver|checkSoftVer" $U/lib/nvrammanager/*.c | head -60
