# A-16: dump ARM functions from objdump text, annotating movw/movt-built addresses with strings
# and bl targets with known function labels. usage: python3 -I A-16-funcdump.py <elf> <dis> <hexaddr>...
import sys, re
elf, dump = sys.argv[1], sys.argv[2]
data = open(elf, 'rb').read(); BASE = 0x10000
ins = {}; order = []
for l in open(dump):
    m = re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s+(.*)', l)
    if m:
        a = int(m.group(1), 16); ins[a] = m.group(3).strip(); order.append(a)
fst = sorted(a for a in order if re.match(r'(push|stmdb\s+sp!)\s*\{.*lr\}', ins[a]))
idx = {a: i for i, a in enumerate(order)}
def s_at(va):
    off = va - BASE
    if 0 <= off < len(data):
        e = data.find(b'\0', off)
        s = data[off:e][:80]
        if len(s) >= 3 and all(32 <= c < 127 or c in (9, 10, 13) for c in s): return s.decode()
    return None
for h in sys.argv[3:]:
    st = int(h, 16)
    import bisect
    nxt = fst[bisect.bisect_right(fst, st)] if bisect.bisect_right(fst, st) < len(fst) else order[-1]
    print(f'\n======== func 0x{st:x} .. 0x{nxt:x}')
    lo = {}
    for a in order[idx[st]:idx[nxt]]:
        t = ins[a]; note = ''
        m = re.match(r'movw\s+(\w+), #\d+\s*@ 0x([0-9a-f]+)', t) or re.match(r'movw\s+(\w+), #(\d+)$', t)
        if m: lo[m.group(1)] = int(m.group(2), 16) if '@' in t else int(m.group(2))
        m = re.match(r'movt\s+(\w+), #(\d+)', t)
        if m and m.group(1) in lo:
            v = (int(m.group(2)) << 16) | lo[m.group(1)]
            s = s_at(v); note = f'   ; =0x{v:x}' + (f' "{s}"' if s else '')
        print(f'{a:6x}: {t}{note}')
