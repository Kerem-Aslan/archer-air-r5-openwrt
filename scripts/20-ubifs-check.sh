#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
cd ~/r5work/extracted/v1.2.2
python3 -I - <<'PY'
import os
R=os.path.expanduser("~/r5work/extracted/v1.2.2/rootfs-ubifs")
z=nz=0; ex=[]
for dp,dn,fn in os.walk(R):
    for f in fn:
        p=os.path.join(dp,f)
        if os.path.islink(p) or not os.path.isfile(p): continue
        d=open(p,'rb').read()
        if not d: continue
        if d.count(0)==len(d): z+=1
        else:
            nz+=1
            if len(ex)<8: ex.append(p.replace(R,''))
print("all-zero files:",z," non-zero:",nz); print("nonzero examples:",ex)
PY
ubireader_display_info rootfs.sqsh 2>&1 | grep -iE "compr|key_hash|fmt_version|flags|default_compr|ro_compat|hash_algo|encrypt" | sort | uniq -c | head -20
ubireader_extract_files -v -o /tmp/ubitest rootfs.sqsh 2>&1 | grep -iE "error|warn|unknown|compr|crypt" | sort | uniq -c | head -15
