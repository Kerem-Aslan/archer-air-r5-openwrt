#!/bin/bash
# Mirror extraction results (no device nodes) from WSL-native workdir to D:
D=/mnt/d/archer-r5-openwrt
mkdir -p $D/decrypted $D/extracted
cp -u ~/r5work/decrypted/*.dec $D/decrypted/
for v in 1.2.2 1.1.6; do
  mkdir -p $D/extracted/v$v
  cp -ru ~/r5work/extracted/v$v/{dts,dtb,fit-list.txt,kernel.itb} $D/extracted/v$v/ 2>/dev/null
done
ls -la $D/extracted/v1.2.2 $D/extracted/v1.2.2/dts
