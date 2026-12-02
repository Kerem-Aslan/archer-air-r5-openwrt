#!/bin/bash
# A-15: grep disassembly file (args: file regex [context])
F=~/r5work/A-work/$1; shift
grep -nE -C ${2:-0} "$1" $F | head -${3:-60}
