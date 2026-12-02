#!/bin/bash
# A-19: partition-table + soft-version/support-list/product-info, fw_env, U-Boot env tools (v1.2.2 + 1.1.6 diff)
R=~/r5work/A-work/rootfs122; R6=~/r5work/extracted/v1.1.6/rootfs
cd $R/etc/partition_config
cat partition-table | tr '\t' ' ' | tr -s ' '; echo
echo "### soft-version"; cat soft-version | xxd | head -6; echo "### 1.1.6 soft-version"; xxd $R6/etc/partition_config/soft-version | head -6
echo "### support-list"; cat support-list; echo; echo "### product-info"; cat product-info; echo
echo "### diff partition-table 1.1.6 vs 1.2.2"; diff $R6/etc/partition_config/partition-table partition-table && echo identical
cd $R
echo "### fw_env / fw_setenv / tp_boot_idx anywhere"
find . -name 'fw_env*' -o -name 'fw_setenv' -o -name 'fw_printenv' | head; ls -la usr/sbin/fw_* sbin/fw_* 2>/dev/null
grep -rIl --exclude-dir=www -E 'tp_boot_idx|fw_setenv|fw_printenv|fw_env' . 2>/dev/null | head -30
grep -rl -a 'tp_boot_idx' usr/bin usr/sbin sbin bin lib usr/lib 2>/dev/null | head
