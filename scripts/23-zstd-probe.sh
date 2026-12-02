#!/bin/bash
cd ~/r5work/extracted/v1.2.2
python3 -I - <<'PY'
import struct, collections
d=open("rootfs.sqsh","rb").read()
print("zstd magic count:", d.count(b"\x28\xb5\x2f\xfd"))
# walk UBIFS nodes in each LEB (LEB size = 126976 for 128K PEB / 2K page)
MAGIC=b"\x31\x18\x10\x06"; leb=126976
cnt=collections.Counter(); samples=[]
i=0
while True:
    i=d.find(MAGIC,i)
    if i<0: break
    ntype=d[i+20]; nlen=struct.unpack_from("<I",d,i+16)[0]
    if ntype==1 and nlen>48:  # UBIFS_DATA_NODE: hdr 24 + key 16 + size 4 + compr_type 2 + compr_size 2 = 48
        size,ct=struct.unpack_from("<IH",d,i+40)
        payload=d[i+48:i+nlen]
        cnt[(ct,payload[:4].hex())]+=1
        if len(samples)<3 and ct==3: samples.append((size,nlen-48,payload[:32].hex()))
    i+=4
print(cnt.most_common(8)); print(samples)
PY
