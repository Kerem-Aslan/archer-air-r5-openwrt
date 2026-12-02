#!/bin/bash
# One-line build status: stage|last item|steps started|errors|running list|make running?
L=~/r5work/build.log
st=$(grep -E "^ make\[2\] " $L | tail -1 | sed "s/^ make\[2\] //")
n=$(grep -cE "^ make\[3\] " $L)
err=$(grep -E "ERROR:|failed to build" $L | tail -2 | tr "\n" " ")
act=$(ps -eo args | grep -oE "time: [a-z]+/[^ \"]+" | sed "s/time: //;s#/compile##;s#/install##" | sort -u | tr "\n" " ")
run=$(pgrep -x make >/dev/null && echo run || echo stop)
echo "$st|$n|$err|$act|$run"
