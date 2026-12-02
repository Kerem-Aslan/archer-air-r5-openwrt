#!/bin/bash
set -e
mkdir -p ~/r5work/gpl && cd ~/r5work/gpl
[ -f GPL_air_r5.tar.gz ] || curl -4 -sSL -o GPL_air_r5.tar.gz "https://static.tp-link.com/upload/gpl-code/2023/202312/20231218/GPL_air_r5.tar.gz"
sha256sum GPL_air_r5.tar.gz
tar -tzf GPL_air_r5.tar.gz > list.txt; wc -l list.txt
grep -iE "u-boot|uboot|bootloader" list.txt | awk -F/ '{print $1"/"$2"/"$3"/"$4"/"$5}' | sort -u | head -20
grep -iE "cmd_bootqca|nm_fwup|httpd|tpl.*recovery|fwup" list.txt | head -20
