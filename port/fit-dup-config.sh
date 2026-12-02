#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# fit-dup-config.sh <fit.itb> <config-name>...
#
# Add extra configuration nodes to an existing FIT image that are exact copies
# of its default configuration. TP-Link's QCA U-Boot picks the FIT config by
# the "config_name" of its own (machid-selected) DTB; when the exact name is
# not known for a board (e.g. config@mp03.3 vs config@mp03.3-c3) every
# candidate can point at the same kernel + DTB.
set -e
f="$1"; shift
def=$(fdtget -t s "$f" /configurations default)
for c in "$@"; do
	[ "$c" = "$def" ] && continue
	fdtput -c "$f" "/configurations/$c"
	for p in $(fdtget -p "$f" "/configurations/$def"); do
		if [ "$p" = "compatible" ]; then
			# string list: let the shell split it into separate strings
			fdtput -t s "$f" "/configurations/$c" "$p" $(fdtget -t s "$f" "/configurations/$def" "$p")
		else
			fdtput -t s "$f" "/configurations/$c" "$p" "$(fdtget -t s "$f" "/configurations/$def" "$p")"
		fi
	done
done
