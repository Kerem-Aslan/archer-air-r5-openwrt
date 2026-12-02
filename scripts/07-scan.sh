#!/bin/bash
W=~/r5work/decrypted; BW=~/.cargo/bin/binwalk
for v in 1.2.2 1.1.6; do echo "=== v$v"; xxd -s 0x230 -l 0x100 $W/r5-v$v.dec; $BW $W/r5-v$v.dec 2>&1 | head -40; done
