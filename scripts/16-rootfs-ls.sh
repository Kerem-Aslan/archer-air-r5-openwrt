#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
echo "### etc/partition_config"; ls -la etc/partition_config; head -c 3000 etc/partition_config/* 2>/dev/null
echo; echo "### iplatform.config"; ls -la etc/iplatform.config; head -50 etc/iplatform.config
echo "### init.d"; ls etc/init.d | tr '\n' ' '; echo
echo "### sbin+usr/sbin+usr/bin notable"; ls sbin usr/sbin usr/bin 2>/dev/null | grep -iE "nvram|upgrade|slp|fw|mtd|ubi|flash|tddp|telnet|dropbear|ssh|debug|diag|cli|tmp|cloud|httpd|uhttpd|lighttpd|ssdk|swconfig|tpsys|factory|reset|led|tether|nm_|hyd|wsplc|easymesh|mesh" | tr '\n' ' '; echo
echo "### config dir"; ls etc/config | tr '\n' ' '; echo
