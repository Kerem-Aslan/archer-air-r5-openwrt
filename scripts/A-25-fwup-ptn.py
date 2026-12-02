# A-25: parse the fwup partition list at 0x1014 of a decrypted R5 image (32-byte name, u32 off rel. 0x1014, u32 size)
import sys, struct
d = open(sys.argv[1], 'rb').read()
B = 0x1014
print('raw @0x1014:'); print(d[B:B+0x60].hex(' ', 4))
o = B
for i in range(16):
    name = d[o:o+32].split(b'\0')[0]
    if not name or not all(32 <= c < 127 for c in name): break
    a, b = struct.unpack('>II', d[o+32:o+40])
    a2, b2 = struct.unpack('<II', d[o+32:o+40])
    print(f'{name.decode():20s} BE off={a:#x} size={b:#x} | LE off={a2:#x} size={b2:#x}')
    o += 40
for nm in (b'support-list', b'soft-version'):
    i = d.find(b'SupportList' if nm == b'support-list' else b'soft_ver:', B)
    print(nm.decode(), '@', hex(i), d[i:i+90])
