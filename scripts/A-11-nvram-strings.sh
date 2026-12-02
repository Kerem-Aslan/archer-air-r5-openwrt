#!/bin/bash
# A-11: ELF info + strings of nvrammanager (v1.2.2 clean extract and v1.1.6), diff
W=~/r5work/A-work
for v in 122:$W/rootfs122 116:$HOME/r5work/extracted/v1.1.6/rootfs; do
  n=${v%%:*}; R=${v#*:}
  readelf -d $R/usr/bin/nvrammanager | grep -E 'NEEDED|SONAME' > $W/nvram$n.needed
  strings -n 4 -t x $R/usr/bin/nvrammanager > $W/nvram$n.strx
  strings -n 4 $R/usr/bin/nvrammanager | sort -u > $W/nvram$n.str
  md5sum $R/usr/bin/nvrammanager
done
echo "### NEEDED 1.2.2"; cat $W/nvram122.needed
echo "### NEEDED diff"; diff $W/nvram116.needed $W/nvram122.needed
echo "### strings only in 1.2.2"; comm -13 $W/nvram116.str $W/nvram122.str
echo "### strings only in 1.1.6"; comm -23 $W/nvram116.str $W/nvram122.str
