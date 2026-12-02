# Verify TP-Link safeloader-style salted MD5 in header (offline)
import sys, hashlib, struct
salt = bytes.fromhex("7a2b15ed9b98596de504ab44ac2a9f4e")
for p in sys.argv[1:]:
    d = open(p, "rb").read()
    size = struct.unpack(">I", d[:4])[0]
    md5 = hashlib.md5(salt + d[0x14:]).hexdigest()
    print(p.split("/")[-1])
    print(f"  size field=0x{size:x} actual=0x{len(d):x} match={size==len(d)}")
    print(f"  md5 field ={d[4:20].hex()}\n  md5 calc  ={md5} match={md5==d[4:20].hex()}")
    print(f"  0x1c..0x1d = {d[0x1c:0x1e]!r}  rsa_ver@0x110={d[0x110:0x114].hex()}  magic@0x114={d[0x114:0x128].hex()}")
