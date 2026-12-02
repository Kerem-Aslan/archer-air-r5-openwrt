# Parse the decrypted inner TP-Link "fwup" partition entries at 0x1014 (static analysis)
import sys, struct
for p in sys.argv[1:]:
    d = open(p, "rb").read()
    print("==", p.split("/")[-1], "len=0x%x" % len(d))
    base = 0x1014; i = base
    for _ in range(8):
        name = d[i:i+32].split(b"\0")[0]
        if not name or not name.isascii(): break
        off, sz, dl = struct.unpack(">III", d[i+32:i+44])
        print(f"  entry@0x{i:x} name={name.decode():14s} off=0x{off:x}(abs 0x{i+off:x}) size=0x{sz:x} len=0x{dl:x}")
        i = i + off + dl if False else (base + off + dl if i == base else i + off + dl)
    u = d.find(b"UBI#")
    print(f"  UBI#@0x{u:x}  ubi_len=0x{len(d)+0x14-u:x} (incl. 0x14 bytes truncated by tp-link-decrypt)  /PEB={(len(d)+0x14-u)/0x20000}")
    print("  0x230:", d[0x230:0x240].hex(), " 0x250:", d[0x250:0x268].hex(), " 0x300:", d[0x300:0x310].hex())
