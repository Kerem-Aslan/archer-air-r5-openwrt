#!/usr/bin/env python3
"""Minimal ath11k board-2.bin reader/writer (offline).
  list  FILE                          -> print board names + data md5
  make  OUT name1=bdf1 [name2=bdf2..] -> build board-2.bin (ATH11K_BD_IE_BOARD entries)
Format: "QCA-ATH11K-BOARD\0" (padded to 4) + IEs {u32 id, u32 len, data, pad4};
IE 0 = BOARD containing sub-IEs 0 = NAME, 1 = DATA."""
import hashlib, struct, sys

MAGIC = b"QCA-ATH11K-BOARD\0"
def pad4(b): return b + b"\0" * ((-len(b)) % 4)

def ies(buf):
    i = 0
    while i + 8 <= len(buf):
        t, l = struct.unpack_from("<II", buf, i)
        yield t, buf[i + 8:i + 8 + l]
        i += 8 + l + ((-l) % 4)

def lst(p):
    d = open(p, "rb").read()
    assert d.startswith(MAGIC), "bad magic"
    for t, body in ies(d[len(pad4(MAGIC)):]):
        names, data = [], None
        for st, sb in ies(body):
            if st == 0: names.append(sb.decode())
            elif st == 1: data = sb
        print(f"IE{t}: names={names} data_len={len(data) if data else 0} md5={hashlib.md5(data).hexdigest() if data else '-'}")

def ie(t, data): return struct.pack("<II", t, len(data)) + pad4(data)

def make(out, pairs):
    blob = pad4(MAGIC)
    for pr in pairs:
        name, bdf = pr.rsplit("=", 1)
        blob += ie(0, ie(0, name.encode()) + ie(1, open(bdf, "rb").read()))
    open(out, "wb").write(blob)
    print("wrote", out)

if __name__ == "__main__":
    if sys.argv[1] == "list":
        for p in sys.argv[2:]: print("==", p); lst(p)
    else:
        make(sys.argv[2], sys.argv[3:])
