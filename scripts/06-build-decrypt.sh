#!/bin/bash
set -e
cd /mnt/d/archer-r5-openwrt/tools/tp-link-decrypt
make 2>&1 | grep -vE "warning|note:|^\s" | tail -5
W=~/r5work
for v in 1.0.0 1.1.6 1.2.2; do
  echo "=== v$v"
  ./bin/tp-link-decrypt $W/encrypted/r5-v$v.bin | grep -E "found|RSA-|verification|written"
  mv -f $W/encrypted/r5-v$v.bin.dec $W/decrypted/r5-v$v.dec
done
cd $W/decrypted; ls -la; sha256sum *.dec
for f in *.dec; do echo "--- $f"; xxd -s 0x100 -l 0x80 $f; done
