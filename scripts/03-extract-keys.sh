#!/bin/bash
# Runs tp-link-decrypt/extract_keys.sh unchanged; only wget is shimmed to use the pre-downloaded cache.
set -e
export PATH="$HOME/.local/bin:/mnt/d/archer-r5-openwrt/tools/shim:$PATH"
command -v ubireader_extract_images >/dev/null || pipx install ubi_reader
cd /mnt/d/archer-r5-openwrt/tools/tp-link-decrypt
echo yes | ./extract_keys.sh > /mnt/d/archer-r5-openwrt/notes/extract_keys.log 2>&1 || echo "extract_keys exit=$?"
tail -25 /mnt/d/archer-r5-openwrt/notes/extract_keys.log
ls -la include/
