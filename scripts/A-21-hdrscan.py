# A-21: scan R5 firmware .bin/.dec files: header fields, fw-type, salted-MD5 validity variants, UBI# position, inner magic
import sys, hashlib, struct, os, glob
salt = bytes.fromhex('7a2b15ed9b98596de504ab44ac2a9f4e')
INNER = bytes.fromhex('aa559dd1a8c88331c969fbbfbcf0d43270c755aa')
OUTER = bytes.fromhex('aa554c5e831f534ba1f8f7c918df8fbf7da155aa')
for p in sys.argv[1:]:
    d = open(p, 'rb').read()
    L = struct.unpack('>I', d[0:4])[0]
    ft = d[0x14:0x14+40].split(b'\n')[0].split(b'\0')[0]
    want = d[4:20]
    res = []
    def chk(name, buf):
        if hashlib.md5(salt + buf).digest() == want: res.append(name)
    chk('salt+f[0x14:L]', d[0x14:L])
    chk('salt+f[0x14:]', d[0x14:])
    z = bytearray(d); z[0x130:0x230] = bytes(0x100); chk('salt+f[0x14:L] sigzero', bytes(z[0x14:L]))
    if hashlib.md5(d[0x14:L]).digest() == want: res.append('nosalt f[0x14:L]')
    ubi = d.find(b'UBI#')
    print(f'{os.path.basename(p)[:60]:60s} size={len(d):#x} hdrlen={L:#x} fw-type={ft!r} u32@0x110={struct.unpack(">I", d[0x110:0x114])[0]:#x} '
          f'outer_magic@0x114={d[0x114:0x128]==OUTER} inner_magic@0x250={d[0x250:0x264]==INNER} UBI#@{ubi:#x} md5match={res or "none"}')
