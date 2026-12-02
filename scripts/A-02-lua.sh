#!/bin/bash
# A-02: dump LuCI firmware/upgrade controllers and scripts
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
for f in usr/lib/lua/luci/controller/admin/firmware.lua usr/lib/lua/luci/controller/upgrade.lua; do
  echo "######## $f"; head -c 200 $f | xxd | head -3; file $f
done
ls -la bin/busybox sbin/sysupgrade sbin/fw sbin/cloudupgrade sbin/cloudupgrade_nor usr/bin/nvrammanager usr/sbin/fwv2_upgrade_timer usr/sbin/dut_auto_upgrade usr/sbin/cloud_upgrade usr/sbin/wlanfw-upgrade.sh usr/sbin/rootfs-backup usr/sbin/smart_home_upgrade lib/upgrade
file sbin/fw sbin/cloudupgrade sbin/cloudupgrade_nor usr/bin/nvrammanager usr/sbin/fwv2_upgrade_timer usr/sbin/dut_auto_upgrade usr/sbin/cloud_upgrade usr/sbin/smart_home_upgrade usr/sbin/rootfs-backup usr/bin/tddp
