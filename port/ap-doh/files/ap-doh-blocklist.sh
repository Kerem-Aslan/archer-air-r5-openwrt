#!/bin/sh
# Fetch the block lists named in /etc/config/ap-doh and hand them to the DNS
# cache. Run by ap-doh-cache when there is no list yet, and weekly by cron.
#
# The lists come from the internet and end up in dnsmasq's configuration, so
# only "block this domain" lines are taken over, nothing else. A failed
# download keeps the previous list. It is stored compressed on flash: no RAM
# for the file, and it is there at boot before the network is.

. /lib/functions.sh

DIR=/etc/ap-doh
OUT=$DIR/blocklist.gz
ALLOW=$DIR/allow.txt
SRC=$DIR/blocklist.src	# the lists it was made from
T=/tmp/ap-doh-blocklist

log() { logger -s -t ap-doh-blocklist "$1"; }

fetch() {
	local n
	if ! curl -sfL --retry 5 --retry-delay 10 --retry-all-errors --max-time 120 \
			--max-filesize 20000000 -o $T.raw "$1"; then
		log "$1: download failed"
		failed=1
		return
	fi
	tr -d '\r' < $T.raw |
		sed -nE 's,^(local|address|server)=/([A-Za-z0-9_.-]+)/(#|0\.0\.0\.0|::)?$,local=/\2/,p' > $T.one
	n=$(wc -l < $T.one)
	if [ "$n" -lt 100 ]; then
		log "$1: not a dnsmasq block list ($n usable lines)"
		failed=1
		return
	fi
	cat $T.one >> $T.new
}

exec 9> /var/lock/ap-doh-blocklist
flock -n 9 || exit 0
trap 'rm -f $T.*' EXIT

config_load ap-doh
config_get_bool enabled main enabled 0
config_get lists main blocklist
[ "$enabled" = 1 ] && [ -n "$lists" ] || exit 0

i=0
while ! ip route | grep -q ^default && [ $i -lt 24 ]; do i=$((i + 1)); sleep 5; done

failed=0
: > $T.new
for url in $lists; do fetch "$url"; done
if [ $failed = 1 ] || [ ! -s $T.new ]; then
	log "block list not updated"
	exit 1
fi

# allow.txt: one domain per line, also allows what is below it
: > $T.allow
[ -f $ALLOW ] && sed -nE 's,^[[:space:]]*([A-Za-z0-9_.-]+)[[:space:]]*$,\1,p' $ALLOW > $T.allow
if [ -s $T.allow ]; then
	sed 's,.*,local=/&/,' $T.allow > $T.drop
	grep -vxFf $T.drop $T.new > $T.one
	sed 's,.*,server=/&/#,' $T.allow >> $T.one
	mv $T.one $T.new
fi

if ! dnsmasq --test -C $T.new 2>/dev/null; then
	log "dnsmasq rejects the block list, keeping the previous one"
	exit 1
fi
if [ -f $OUT ] && zcat $OUT | cmp -s - $T.new; then
	echo "$lists" > $SRC
	log "block list unchanged"
	exit 0
fi
mkdir -p $DIR
gzip -c $T.new > $OUT.tmp && mv $OUT.tmp $OUT || { rm -f $OUT.tmp; log "no space for the block list"; exit 1; }
echo "$lists" > $SRC
log "block list updated: $(grep -c ^local= $T.new) domains"
/etc/init.d/ap-doh-cache restart 9>&-
