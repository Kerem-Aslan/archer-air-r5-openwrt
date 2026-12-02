#!/bin/bash
# A-06: re-extract v1.2.2 UBIFS rootfs into a separate work dir (not touching extracted tree), capture errors
export PATH="$HOME/.local/bin:$PATH"
O=~/r5work/A-work/rootfs122
rm -rf $O; mkdir -p ~/r5work/A-work
ubireader_extract_files -k -o $O ~/r5work/extracted/v1.2.2/rootfs.sqsh > ~/r5work/A-work/extract122.log 2>&1
echo "rc=$?"; wc -l ~/r5work/A-work/extract122.log; sort ~/r5work/A-work/extract122.log | cut -c1-150 | uniq -c | sort -rn | head -20
xxd $O/bin/busybox 2>/dev/null | head -2; xxd $O/usr/bin/nvrammanager | head -2
