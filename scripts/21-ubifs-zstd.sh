#!/bin/bash
# ubi_reader needs the zstandard module for UBIFS zstd (default_compr=3) nodes
export PATH="$HOME/.local/bin:$PATH"
pipx inject ubi-reader zstandard 2>&1 | tail -1
cd ~/r5work/extracted/v1.2.2 && rm -rf rootfs-ubifs.new
ubireader_extract_files -k -o rootfs-ubifs.new rootfs.sqsh 2>&1 | grep -iE "error|zstd" | sort | uniq -c | head -5
python3 -I - <<'PY'
import os
R=os.path.expanduser("~/r5work/extracted/v1.2.2/rootfs-ubifs.new")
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
head -c 200 rootfs-ubifs.new/etc/config/network
