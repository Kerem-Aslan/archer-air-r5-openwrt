#!/bin/bash
set -e
T=$(mktemp -d); cp ~/r5work/extracted/v1.2.2/kernel.itb $T/k.itb
sh /mnt/d/archer-r5-openwrt/port/fit-dup-config.sh $T/k.itb config@mp03.3-c3 config@test-a config@test-b
dumpimage -l $T/k.itb | grep -A3 -E "Configuration [0-9]|Default" | grep -vE "^--" | tail -16
fdtget -p $T/k.itb /configurations/config@test-a; fdtget -t s $T/k.itb /configurations/config@test-a fdt
rm -rf $T
