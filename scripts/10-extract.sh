#!/bin/bash
# Extract UBI -> volumes -> squashfs rootfs, FIT -> kernel/dtbs (static only, nothing executed)
set -e
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
W=~/r5work
for v in 1.2.2 1.1.6; do
  f=$W/decrypted/r5-v$v.dec; o=$W/extracted/v$v; rm -rf $o; mkdir -p $o; cd $o
  off=$(grep -abo -m1 'UBI#' $f | cut -d: -f1); echo "=== v$v UBI at $(printf 0x%x $off)"
  dd if=$f of=ubi.img bs=4M iflag=skip_bytes skip=$off status=none
  ubireader_display_info ubi.img | grep -E "Volume Name|vol_type|alignment|Volume Size|PEB Size|Min I/O|VID Header|Data Offset" | sort | uniq -c | head -20
  ubireader_extract_images -o vols ubi.img; ls -la vols/*/
  K=$(ls vols/*/*kernel*.ubifs); R=$(ls vols/*/*ubi_rootfs*.ubifs)
  cp $K kernel.itb; cp $R rootfs.sqsh; file kernel.itb rootfs.sqsh
  dumpimage -l kernel.itb > fit-list.txt; cat fit-list.txt | grep -vE "^\s*$" | head -60
  unsquashfs -no-xattrs -ignore-errors -q -d rootfs rootfs.sqsh >/dev/null 2>&1 || true
  unsquashfs -s rootfs.sqsh | head -12
  echo "rootfs files: $(find rootfs -type f | wc -l)"
done
