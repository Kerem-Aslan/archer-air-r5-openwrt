#!/bin/bash
# A-18: salt search (both byte orders + hex text), country strings, partition table, fw_env, misc configs
R=~/r5work/A-work/rootfs122; R6=~/r5work/extracted/v1.1.6/rootfs
B=$R/usr/bin/nvrammanager
echo "### strings @0x3035c/0x30370/0x3535c/0x35370 (popen mode / country prefix)"
for a in 0x3035c 0x30370 0x3535c 0x35370; do printf "%s: " $a; dd if=$B bs=1 skip=$(( a - 0x10000 )) count=8 status=none | xxd -p; done
echo "### salt search (raw, reversed, hex-text) in both rootfs trees"
python3 -I - "$R" "$R6" <<'PY'
import os,sys
salt=bytes.fromhex('7a2b15ed9b98596de504ab44ac2a9f4e')
pats={'raw':salt,'rev':salt[::-1],'hex':salt.hex().encode(),'HEX':salt.hex().upper().encode()}
for root in sys.argv[1:]:
    for dp,dn,fn in os.walk(root):
        for f in fn:
            p=os.path.join(dp,f)
            if os.path.islink(p) or not os.path.isfile(p): continue
            try: d=open(p,'rb').read()
            except Exception: continue
            for k,v in pats.items():
                i=d.find(v)
                if i>=0: print(k, p.replace(root,'<'+os.path.basename(os.path.dirname(os.path.dirname(root)))+'>'), hex(i))
PY
echo "### fw_env.config"; cat $R/etc/fw_env.config 2>&1
echo "### partition-table (file type + head)"; file $R/etc/partition_config/*; ls -la $R/etc/partition_config/
head -c 2048 $R/etc/partition_config/partition-table | xxd | head -40
