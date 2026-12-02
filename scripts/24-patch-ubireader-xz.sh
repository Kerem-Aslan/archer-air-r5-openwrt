#!/bin/bash
set -e
export PATH="$HOME/.local/bin:$PATH"
V=$(ls -d ~/.local/share/pipx/venvs/ubi-reader/lib/python3*/site-packages/ubireader)
python3 -I /mnt/d/archer-r5-openwrt/scripts/patch_ubireader_xz.py $V/ubifs/misc.py
cd ~/r5work/extracted/v1.2.2 && rm -rf rootfs-ubifs
ubireader_extract_files -k -o rootfs-ubifs rootfs.sqsh 2>&1 | grep -iE "error" | sed 's/:.*//' | sort | uniq -c | head -5
python3 -I - <<'PY'
import os
R=os.path.expanduser("~/r5work/extracted/v1.2.2/rootfs-ubifs")
z=nz=0
for dp,dn,fn in os.walk(R):
    for f in fn:
        p=os.path.join(dp,f)
        if os.path.islink(p) or not os.path.isfile(p): continue
        d=open(p,'rb').read()
        if d and d.count(0)==len(d): z+=1
        elif d: nz+=1
print("all-zero files:",z," non-zero:",nz)
PY
head -c 200 rootfs-ubifs/etc/config/network; echo; file rootfs-ubifs/usr/bin/nvrammanager rootfs-ubifs/bin/busybox
