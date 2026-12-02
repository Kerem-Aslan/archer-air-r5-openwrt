#!/bin/bash
# A-05: inspect ubireader installation and its compression support
export PATH="$HOME/.local/bin:$PATH"
ls -la ~/.local/bin | head -30
head -1 ~/.local/bin/ubireader_extract_files
PY=$(head -1 ~/.local/bin/ubireader_extract_files | sed 's/^#!//')
$PY -I -c "import ubireader,os;print(ubireader.__file__)"
$PY -I -c "import zstandard;print('zstd',zstandard.__version__)" 2>&1 | tail -1
$PY -I -c "import lzo;print('lzo ok')" 2>&1 | tail -1
D=$($PY -I -c "import ubireader,os;print(os.path.dirname(ubireader.__file__))")
grep -rn -i "zstd\|COMPR" $D/ubifs/defines.py $D/ubifs/misc.py 2>/dev/null | head -20
$PY -I -m pip --version 2>&1; which zstd pip3 pipx 2>&1
