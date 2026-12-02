#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
echo "### partition_config"; cat etc/partition_config | head -60
echo "### iplatform.config (filtered)"; grep -iE "eth|lan|wan|switch|port|phy|model|product|led|gpio|nand|flash|mtd|ubi|dual|boot|wps|reset|button|mesh|ssh|telnet|debug" etc/iplatform.config | head -80
echo "### fstab"; cat etc/fstab
echo "### ls bootfs ini tp_data"; ls -la bootfs ini tp_data | head -40
