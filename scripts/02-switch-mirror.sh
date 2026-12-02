#!/bin/bash
# Run as root. Switches apt to a fast mirror (archive.ubuntu.com timed out from this network).
set -e
pkill -x apt-get || true; sleep 2
pkill -f /usr/lib/apt/methods/ || true
f=/etc/apt/sources.list.d/ubuntu.sources
[ -f $f.orig ] || cp -a $f $f.orig
sed -i -e 's#http://archive.ubuntu.com/ubuntu/\?#http://mirrors.edge.kernel.org/ubuntu/#' -e 's#http://security.ubuntu.com/ubuntu/\?#http://mirrors.edge.kernel.org/ubuntu/#' $f
grep ^URIs $f
dpkg --configure -a || true
