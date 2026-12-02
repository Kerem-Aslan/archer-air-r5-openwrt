import sys, hashlib
salt = bytes.fromhex("7a2b15ed9b98596de504ab44ac2a9f4e")
d = bytearray(open(sys.argv[1], "rb").read()); want = bytes(d[4:20])
z = bytearray(d); z[0x130:0x230] = bytes(0x100)
cands = {"plain":bytes(d[0x14:]), "sigzero":bytes(z[0x14:]), "from0x130":bytes(d[0x130:]), "from0x230":bytes(d[0x230:])}
for n,b in cands.items():
    for sn,s in (("salt",salt),("nosalt",b"")):
        if hashlib.md5(s+b).digest()==want: print("MATCH", n, sn)
print("done")
