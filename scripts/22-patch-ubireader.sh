#!/bin/bash
# Patch ubi_reader so UBIFS zstd frames without content-size can be decompressed (max 4096 B per data node)
set -e
export PATH="$HOME/.local/bin:$PATH"
V=$(ls -d ~/.local/share/pipx/venvs/ubi-reader/lib/python3*/site-packages/ubireader)
sed -n 60,95p $V/ubifs/misc.py
[ -f $V/ubifs/misc.py.orig ] || cp $V/ubifs/misc.py $V/ubifs/misc.py.orig
python3 -I - "$V/ubifs/misc.py" <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read()
old=re.search(r"( *)elif ctype == UBIFS_COMPR_ZSTD:\n(.*?)\n(\s*)except", s, re.S)
print("BLOCK:\n"+old.group(0))
PY
