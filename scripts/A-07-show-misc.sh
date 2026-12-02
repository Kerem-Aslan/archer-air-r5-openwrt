#!/bin/bash
D=/home/kerem/.local/share/pipx/venvs/ubi-reader/lib/python3.14/site-packages/ubireader
sed -n 80,100p $D/ubifs/misc.py; ls -la --time-style=full-iso $D/ubifs/misc.py* $D/ubifs/__pycache__/misc*
diff $D/ubifs/misc.py.orig $D/ubifs/misc.py
