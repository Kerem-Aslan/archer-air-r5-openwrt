#!/bin/bash
for m in http://archive.ubuntu.com/ubuntu http://tr.archive.ubuntu.com/ubuntu http://mirrors.edge.kernel.org/ubuntu https://ftp.linux.org.tr/ubuntu http://mirror.rabisu.com/ubuntu https://mirror.init7.net/ubuntu; do
  r=$(timeout 15 curl -4 -sL -o /dev/null -r 0-8000000 -w "%{http_code} %{speed_download}" "$m/ls-lR.gz" 2>/dev/null || echo "timeout")
  echo "$m -> $r"
done
