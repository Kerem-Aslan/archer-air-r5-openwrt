#!/bin/bash
# A-24: download monitors + cloud_account upgrade strings + web JS upgrade API
R=~/r5work/A-work/rootfs122; cd $R
for f in usr/sbin/manual_fw_download_monitor usr/sbin/cloud_fw_download_monitor; do echo "######## $f"; file -b $f; if file -b $f | grep -q text; then cat $f; else strings -n 5 $f | grep -iE 'nvram|upgrade|sysupgrade|firmware|\.bin|cloud' | head -20; fi; done
echo "######## cloud_account.lua upgrade-related strings"
strings -n 4 usr/lib/lua/luci/controller/admin/cloud_account.lua | grep -iE 'nvrammanager|sysupgrade|cloud_up|upd_fm|cloud_up_fw|fw_check|download|https?://' | sort -u | head -40
echo "######## web JS"
ls www/webpages/js | grep -iE 'firm|upgr' 
for f in www/webpages/js/firmware-C-0jGdHM.js www/webpages/js/upgradeToken-CTwmTgJt.js; do echo "-- $f"; zcat -f $f | tr ';,' '\n\n' | grep -iE 'admin/firmware|form=|\.bin|upgrade' | head -15; done
zcat -f www/webpages/js/upgrade-YHErww6e.js.gz | tr ';,' '\n\n' | grep -iE 'admin/firmware|form=|\.bin|accept|size' | head -20
