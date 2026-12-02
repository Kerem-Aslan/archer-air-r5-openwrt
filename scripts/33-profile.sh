#!/bin/bash
P=~/r5work/extracted/v1.2.2/rootfs-ubifs/etc/partition_config
python3 -I /mnt/d/archer-r5-openwrt/scripts/decrypt_tpcfg.py $P/profile | grep -iE "^==|ledctrl|gmac|switch|wan|lan|port|eth|phy|rtl|8221|usb|button|wps|flash|nand|dual|boot|ssh|telnet|config profile|config " | head -80
xxd $P/partition-table | head -5
