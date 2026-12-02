#!/bin/bash
# A-23: who invokes nvrammanager -u/-c, sysupgrade, mtd write, ubiformat; tddp upgrade strings; U-Boot/recovery hints
R=~/r5work/A-work/rootfs122; cd $R
echo "### files referencing upgrade entry points (text + binary)"
grep -rl -a -E 'nvrammanager -u|nvrammanager -c|/sbin/sysupgrade|cloudupgrade|ubiformat|mtd write|mtd -e' --exclude-dir=www . 2>/dev/null | sort | head -40
echo "### tddp strings (upgrade/firmware/flash)"; strings -n 5 usr/bin/tddp | grep -iE 'upgrade|firmware|flash|nvram|mtd|sysupgrade|md5|rsa|\.bin' | head -30
echo "### tdpServer / tmpd / tpapp upgrade strings"
for b in usr/bin/tdpServer usr/bin/tmpd usr/sbin/tmpd usr/bin/tmpserver usr/bin/cloud-client usr/bin/cloud-brd; do [ -f $b ] && { echo "-- $b"; strings -n 6 $b | grep -iE 'upgrade|fw_|firmware|nvrammanager|sysupgrade|cloud_up' | head -15; }; done
echo "### U-Boot / recovery hints"
grep -rI -l -E '192\.168\.0\.(1|66|86|2|225)\b' etc lib usr/sbin sbin 2>/dev/null | head
grep -rI -h -iE 'tftp|recovery|failsafe|httpd recovery|web recovery|uboot|u-boot' etc lib sbin usr/sbin 2>/dev/null | grep -v '^\s*#' | sort -u | head -30
strings -n 6 usr/sbin/fw_printenv | grep -iE 'env|mtd|config' | head
echo "### web JS upgrade endpoints"
for f in www/webpages/js/firmware-*.js www/webpages/js/upgrade*.js*; do echo "-- $f"; (zcat -f $f) | grep -oE '.{0,60}(firmware\?form=|form=upgrade|\.bin|fwup_check|upgrade_type|size).{0,60}' | head -12; done
