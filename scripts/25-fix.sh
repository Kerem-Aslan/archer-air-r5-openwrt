#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
V=$(ls -d ~/.local/share/pipx/venvs/ubi-reader/lib/python3*/site-packages/ubireader)
grep -n -A6 "UBIFS_COMPR_ZSTD:" $V/ubifs/misc.py | head -12
python3 -I -c "import ast,sys; ast.parse(open('$V/ubifs/misc.py').read())" 2>&1 | tail -3
