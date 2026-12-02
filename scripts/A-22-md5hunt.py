# A-22: try to identify what the 16-byte field at 0x04 of genuine "Cloud" images covers.
# usage: python3 -I A-22-md5hunt.py <encrypted.bin> <decrypted.dec>
import sys, hashlib, struct
salt = bytes.fromhex('7a2b15ed9b98596de504ab44ac2a9f4e')
enc = open(sys.argv[1], 'rb').read(); dec = open(sys.argv[2], 'rb').read()
want = enc[4:20]
print('field@0x04 enc =', want.hex(), ' dec =', dec[4:20].hex())
print('dec[0x230:0x240]=', dec[0x230:0x240].hex(), ' dec[0x300:0x310]=', dec[0x300:0x310].hex(), ' enc[0x230:0x240]=', enc[0x230:0x240].hex())
hits = []
def t(name, buf):
    for sn, s in (('salt', salt), ('nosalt', b''), ('salt-suffix', None)):
        h = hashlib.md5(buf + salt).digest() if s is None else hashlib.md5(s + buf).digest()
        if h == want: hits.append(f'{name} [{sn}]')
for nm, d in (('enc', enc), ('dec', dec)):
    L = len(d)
    for start in (0, 4, 0x14, 0x110, 0x130, 0x230, 0x250, 0x254, 0x300, 0x1000, 0x1014):
        for end in (L, L - 0x14, L - 0x10, L - 0x20):
            if end <= start: continue
            t(f'{nm}[{start:#x}:{end:#x}]', d[start:end])
            z = bytearray(d); z[0x130:0x230] = bytes(0x100)
            if start < 0x230: t(f'{nm}[{start:#x}:{end:#x}] sigzero', bytes(z[start:end]))
            z2 = bytearray(d); z2[4:20] = salt
            if start <= 4: t(f'{nm}[{start:#x}:{end:#x}] field=salt', bytes(z2[start:end]))
            z3 = bytearray(z2); z3[0x130:0x230] = bytes(0x100)
            if start <= 4: t(f'{nm}[{start:#x}:{end:#x}] field=salt+sigzero', bytes(z3[start:end]))
print('hits:', hits or 'none')
