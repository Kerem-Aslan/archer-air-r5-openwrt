#!/bin/bash
N=~/r5work/extracted/v1.2.2/rootfs-ubifs/usr/bin/nvrammanager
md5sum $N
python3 -I - "$N" <<'PY'
import sys
d=open(sys.argv[1],'rb').read()
salt=bytes.fromhex("7a2b15ed9b98596de504ab44ac2a9f4e")
print("salt offsets:", [hex(i) for i in range(len(d)) if d.startswith(salt,i)])
for s in (b"fw-type:", b"Cloud", b"Proud", b"BgIAAAwk", b"BgIAAACk", b"firmware_checked", b"handle_fw_cloud"):
    i=d.find(s); print(s, hex(i) if i>=0 else None, d.count(s))
PY
readelf -S $N | grep -E " \.data | \.rodata | \.text "
