#!/bin/bash
W=~/r5work/decrypted
for v in 1.2.2 1.1.6; do echo "=== v$v"
 f=$W/r5-v$v.dec
 dd if=$f bs=1 skip=$((0x300)) count=$((0x42000-0x300)) 2>/dev/null | strings -n 4 -t x | awk '{printf "0x%x %s\n", strtonum("0x"$1)+0x300, substr($0, index($0,$2))}' | head -80
done
