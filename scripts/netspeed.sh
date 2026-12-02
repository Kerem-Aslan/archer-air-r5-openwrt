#!/bin/bash
for u in http://archive.ubuntu.com/ubuntu/ls-lR.gz https://static.tp-link.com/resources/gpl/rtk-maple_gpl.tar.gz; do
  timeout 20 curl -4 -s -o /dev/null -r 0-20000000 -w "ipv4 %{remote_ip} %{speed_download} B/s connect=%{time_connect}s\n" "$u" || echo "fail $u"
done
timeout 10 curl -6 -s -o /dev/null -w "ipv6 %{http_code}\n" http://archive.ubuntu.com/ || echo "ipv6 fail/timeout"
