#!/bin/bash
# Push r5-pr to the user's fork. The GitHub token comes in via $GHT (WSLENV) and is only used in an http header.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
[ -n "$GHT" ] || { echo "no token"; exit 1; }
cd ~/openwrt-nss-pr
H="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GHT" | base64 -w0)"
git -c http.extraheader="$H" push --force https://github.com/Kerem-Aslan/openwrt-nss-edma.git r5-pr:archer-air-r5-v1 2>&1 | grep -v -i authorization
git log --oneline -2
