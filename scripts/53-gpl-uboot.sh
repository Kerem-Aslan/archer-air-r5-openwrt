#!/bin/bash
cd ~/r5work/gpl
grep -E "feeds/bootloader/|qca/src/u-boot|qca/src/.*boot" list.txt | awk -F/ 'NF>=7{print $1"/"$2"/"$3"/"$4"/"$5"/"$6"/"$7}' | sort -u | head -20
grep -iE "bootqca|board/qca/arm|ipq5018" list.txt | grep -iE "u-boot|uboot|boot" | head -15
grep -E "product_configs/air_r5/" list.txt | head -30
