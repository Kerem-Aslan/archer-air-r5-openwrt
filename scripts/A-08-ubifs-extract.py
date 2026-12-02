# A-08: private UBIFS extractor wrapper around a *copy* of ubi_reader, with a fixed decompressor
# for TP-Link's compr_type=3 (probe: zstd without content-size, or xz). Usage:
#   python -I A-08-ubifs-extract.py <ubireader_pkg_parent> <ubifs_image> <outdir>
import sys, os, lzma, zlib
sys.path.insert(0, sys.argv[1])
import zstandard
import ubireader.ubifs.misc as M
from ubireader.ubifs.defines import *
stats = {}
def decompress(ctype, unc_len, data):
    k = (ctype, bytes(data[:4]).hex())
    stats[k] = stats.get(k, 0) + 1
    if ctype == UBIFS_COMPR_LZO:
        from lzallright import LZOCompressor
        return LZOCompressor.decompress(data, output_size_hint=unc_len)
    if ctype == UBIFS_COMPR_ZLIB:
        return zlib.decompress(data, -11)
    if ctype == 3:
        if data[:6] == b'\xfd7zXZ\x00':
            return lzma.decompress(data)
        d = zstandard.ZstdDecompressor().decompressobj()
        return d.decompress(bytes(data))
    return data
M.decompress = decompress
from ubireader.ubifs import ubifs as UBIFS
from ubireader.ubifs.output import extract_files
from ubireader.utils import guess_leb_size
from ubireader.ubi_io import ubi_file
from ubireader import settings
settings.warn_only_block_read_errors = True
settings.ignore_block_header_errors = True
img, out = sys.argv[2], sys.argv[3]
leb = guess_leb_size(img)
uf = ubi_file(img, leb)
u = UBIFS(uf)
os.makedirs(out, exist_ok=True)
extract_files(u, out, perms=False)
print('compression stats (ctype, first4bytes): count')
for k, v in sorted(stats.items(), key=lambda x: -x[1])[:10]: print(k, v)
