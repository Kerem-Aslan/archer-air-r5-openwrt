#!/bin/bash
# A-03: check whether extracted files are intact (all-zero files => broken UBIFS extraction)
for R in ~/r5work/extracted/v1.2.2/rootfs-ubifs ~/r5work/extracted/v1.1.6/rootfs; do
 echo "===== $R"; cd $R || continue
 for f in bin/busybox usr/bin/nvrammanager sbin/fw sbin/sysupgrade usr/lib/lua/luci/controller/admin/firmware.lua; do
   printf "%-50s " $f; python3 -I -c "import sys;d=open(sys.argv[1],'rb').read();print(len(d),'nonzero=',sum(1 for b in d if b),d[:16])" $f 2>&1
 done
 echo "zero-files count:"; python3 -I - <<'PY'
import os
tot=z=0
for dp,dn,fn in os.walk('.'):
    for f in fn:
        p=os.path.join(dp,f)
        if os.path.islink(p) or not os.path.isfile(p): continue
        d=open(p,'rb').read(4096)
        tot+=1
        if d and not any(d): z+=1
print('files',tot,'zero-prefix',z)
PY
done
ls -la ~/r5work/extracted/v1.2.2/ ~/r5work/extracted/v1.2.2/vols ~/r5work/extracted/v1.1.6/vols
file ~/r5work/extracted/v1.2.2/rootfs.sqsh ~/r5work/extracted/v1.2.2/vols/*
