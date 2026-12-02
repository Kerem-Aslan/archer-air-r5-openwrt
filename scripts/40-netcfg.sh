#!/bin/bash
B=~/r5work/B-work
grep -n -iE "lan_port|wan_ifname|small_mem" $B/dec116/profile.xml
python3 -I - <<'PY'
import re,os
for p in [os.path.expanduser("~/r5work/B-work/dec/default-config.xml")]:
    s=open(p,encoding="latin1").read()
    for sec in ("network","switch","portspeed","iptv"):
        m=re.search(r"<%s\b.*?</%s>"%(sec,sec), s, re.S)
        if m: print("#####",sec); print(re.sub(r"\n\s*\n","\n",m.group(0))[:2500])
PY
