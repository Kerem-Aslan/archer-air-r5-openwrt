#!/bin/bash
# A-08: copy ubi_reader package (pristine misc.py.orig) to private dir, extract v1.2.2 rootfs with fixed decompressor
W=~/r5work/A-work; mkdir -p $W/pylib
V=/home/kerem/.local/share/pipx/venvs/ubi-reader
SP=$V/lib/python3.14/site-packages
rm -rf $W/pylib/ubireader; cp -r $SP/ubireader $W/pylib/; rm -rf $W/pylib/ubireader/ubifs/__pycache__
[ -f $W/pylib/ubireader/ubifs/misc.py.orig ] && cp $W/pylib/ubireader/ubifs/misc.py.orig $W/pylib/ubireader/ubifs/misc.py
rm -rf $W/rootfs122
$V/bin/python -I /mnt/d/archer-r5-openwrt/scripts/A-08-ubifs-extract.py $W/pylib ~/r5work/extracted/v1.2.2/rootfs.sqsh $W/rootfs122 > $W/extract122.log 2>&1
echo rc=$?; tail -15 $W/extract122.log; grep -c Warn $W/extract122.log
xxd $W/rootfs122/usr/bin/nvrammanager | head -2
python3 -I - <<'PY'
import os
os.chdir(os.path.expanduser('~/r5work/A-work/rootfs122'))
tot=z=0
for dp,dn,fn in os.walk('.'):
    for f in fn:
        p=os.path.join(dp,f)
        if os.path.islink(p) or not os.path.isfile(p): continue
        d=open(p,'rb').read(4096); tot+=1
        if d and not any(d): z+=1; print('ZERO',p) if z<10 else None
print('files',tot,'zero-prefix',z)
PY
