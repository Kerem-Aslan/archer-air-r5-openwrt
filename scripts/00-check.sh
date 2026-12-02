#!/bin/bash
. /etc/os-release; echo "$PRETTY_NAME"; uname -r
for t in binwalk dtc ubireader_extract_images unsquashfs xxd make gcc git python3 pipx cargo nm file strings jq 7z sasquatch; do printf "%-26s %s\n" $t "$(command -v $t || echo -)"; done
apt-cache policy binwalk device-tree-compiler squashfs-tools 2>/dev/null | grep -E "^[a-z]|Candidate"
