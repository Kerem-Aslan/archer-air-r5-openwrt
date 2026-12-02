# TP-Link UBIFS uses compr type 3 for XZ (vendor patch; mainline 3 = ZSTD). Patch ubi_reader's decompress().
import sys
p = sys.argv[1]
s = open(p + ".orig").read()
old = "            return zstandard.decompress(data, max_output_size=unc_len)"
new = ("            if data[:6] == bytes.fromhex('fd377a585a00'):  # TP-Link vendor UBIFS: type 3 = XZ\n"
       "                import lzma\n"
       "                return lzma.decompress(data)\n" + old)
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
print("patched", p)
