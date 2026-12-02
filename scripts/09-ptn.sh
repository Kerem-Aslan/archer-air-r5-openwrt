#!/bin/bash
W=~/r5work/decrypted
for v in 1.2.2 1.1.6; do f=$W/r5-v$v.dec; echo "=== v$v size=$(stat -c%s $f)"
 xxd -s 0x300 -l 0x40 $f; echo ...; xxd -s 0xff0 -l 0x60 $f; echo ...; xxd -s 0x1200 -l 0x80 $f | tail -5
 echo "-- tail"; tail -c 64 $f | xxd
done
