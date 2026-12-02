#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
sed -n 230,260p $U/lib/nvrammanager/nm_fwup.c
echo ...........
sed -n 480,620p $U/lib/nvrammanager/nm_fwup.c
