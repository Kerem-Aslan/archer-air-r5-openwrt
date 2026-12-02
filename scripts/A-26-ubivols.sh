#!/bin/bash
# A-26: UBI volume table of the stock 1.2.2 / 1.1.6 update images (read-only)
export PATH="$HOME/.local/bin:$PATH"
for v in 1.2.2 1.1.6; do echo "== v$v"; ubireader_display_info ~/r5work/extracted/v$v/ubi.img 2>/dev/null | grep -E "Volume Name|vol_type|Volume Size|PEB Size|Min I/O|autoresize|Image Size" | sed 's/^\s*//' | sort | uniq -c; done
ls -la ~/r5work/extracted/v1.2.2/vols/ubi.img/
