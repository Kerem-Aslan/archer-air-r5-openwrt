#!/bin/bash
set -e
export PATH="$HOME/.local/bin:$PATH"
W=~/r5work/extracted
# v1.2.2 rootfs is UBIFS
cd $W/v1.2.2; rm -rf rootfs; ubireader_extract_files -k -o rootfs-ubifs rootfs.sqsh >/dev/null 2>&1 || true
ls rootfs-ubifs | head; echo "v1.2.2 rootfs files: $(find rootfs-ubifs -type f | wc -l)"
for v in 1.2.2 1.1.6; do
  cd $W/v$v; mkdir -p dtb dts
  n=$(grep -c "Type:         Flat Device Tree" fit-list.txt)
  for i in $(seq 1 $n); do
    name=$(grep -E "^ Image $i " fit-list.txt | sed 's/.*(\(.*\)).*/\1/')
    dumpimage -T flat_dt -p $i -o dtb/$name.dtb kernel.itb >/dev/null
    dtc -I dtb -O dts -o dts/$name.dts dtb/$name.dtb 2>/dev/null
    echo "v$v $name: model=$(grep -m1 'model =' dts/$name.dts | sed 's/.*= //') compat=$(grep -m1 '	compatible =' dts/$name.dts | sed 's/.*= //')"
  done
  dumpimage -T flat_dt -p 0 -o kernel.lzma kernel.itb >/dev/null; xz -dc --format=lzma kernel.lzma > Image 2>/dev/null || lzma -dc kernel.lzma > Image; ls -la Image
  strings Image | grep -m3 -E "Linux version|QSDK|SPF"
done
