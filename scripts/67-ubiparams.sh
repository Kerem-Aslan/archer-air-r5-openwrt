#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
for v in 1.1.6 1.2.2; do echo "=== $v"; ubireader_display_info ~/r5work/extracted/v$v/ubi.img 2>/dev/null | grep -E "Image Sequence|vid_hdr_offset|data_offset|Volume Name|vol_type|reserved_pebs|alignment|upd_marker|flags|name_len|Min I/O|PEB Size|LEB Size|Total Block|Data Block|Layout Block|Internal Volume|Unknown Block|Free Block" | sed 's/^\s*//' | sort | uniq -c | head -30; done
cat ~/r5work/extracted/v1.1.6/rootfs/etc/rc.local | grep -v "^\s*#" | grep -v "^\s*$"
ls -la ~/r5work/extracted/v1.1.6/rootfs/usr/sbin/telnetd ~/r5work/extracted/v1.1.6/rootfs/bin/busybox 2>&1 | cut -c1-120
