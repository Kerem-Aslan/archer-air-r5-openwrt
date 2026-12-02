#!/bin/bash
U=~/r5work/gpl/GPL_air_r5/QCASPF11_4/ilq-11-4_cs_qca/qca/src/u-boot-2016
sed -n 262,330p $U/board/qca/arm/common/cmd_bootqca.c
