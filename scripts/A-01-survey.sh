#!/bin/bash
# A-01: locate upgrade-related files in v1.2.2 and v1.1.6 rootfs (read-only)
R=~/r5work/extracted/v1.2.2/rootfs-ubifs
echo "### dirs"; ls ~/r5work/extracted/ ~/r5work/extracted/*/ ~/r5work/decrypted/ 2>&1
cd $R || exit 1
echo "### candidate files"
find . \( -iname '*upgrade*' -o -iname '*nvram*' -o -iname '*sysupgrade*' -o -iname 'fw' -o -iname '*fwup*' -o -iname '*firmware*' -o -iname '*cloud*' -o -iname 'fw_env*' -o -iname '*partition*' -o -iname '*tddp*' -o -iname '*rollback*' -o -iname 'tp_data*' -o -iname '*backup*' -o -iname '*preinit*' -o -iname '*mtd*' -o -iname '*ubi*' \) 2>/dev/null | grep -v '^./sys' | head -200
echo "### arch"; file bin/busybox 2>/dev/null; readelf -h bin/busybox | grep -E 'Class|Machine'
