# A-14: static string cross-reference for a non-PIE 32-bit ARMv7 ELF.
# Handles movw/movt pairs and literal-pool ldr. usage:
#   python3 -I A-14-xref.py <elf> <objdump.txt> <pattern> [<pattern>...]
import sys, re, bisect
elf, dump = sys.argv[1], sys.argv[2]
pats = sys.argv[3:]
data = open(elf, 'rb').read()
BASE = 0x10000
ins = {}; order = []
for l in open(dump):
    m = re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s+(.*)', l)
    if m:
        a = int(m.group(1), 16); ins[a] = (int(m.group(2), 16), m.group(3).strip()); order.append(a)
fstarts = sorted(a for a in order if re.match(r'(push|stmdb\s+sp!)\s*\{.*lr\}', ins[a][1]))
def func_of(a):
    i = bisect.bisect_right(fstarts, a) - 1
    return fstarts[i] if i >= 0 else 0
# constant table: addr -> value from movw/movt
consts = {}
lastmovw = {}
for a in order:
    t = ins[a][1]
    m = re.match(r'movw\s+(r\d+|ip|lr|fp), #\d+\s*@ 0x([0-9a-f]+)', t) or re.match(r'movw\s+(r\d+|ip|lr|fp), #(\d+)$', t)
    if m:
        v = int(m.group(2), 16) if '@' in t else int(m.group(2)); lastmovw[m.group(1)] = (a, v); continue
    m = re.match(r'movt\s+(r\d+|ip|lr|fp), #(\d+)', t)
    if m and m.group(1) in lastmovw:
        a0, lo = lastmovw.pop(m.group(1)); consts.setdefault((int(m.group(2)) << 16) | lo, []).append(a0)
    m = re.search(r'ldr\s+\w+, \[pc, #-?\d+\]\s*@ ([0-9a-f]+)', t)
    if m:
        la = int(m.group(1), 16)
        if la in ins: consts.setdefault(ins[la][0], []).append(a)
for p in pats:
    seen = set()
    for m in re.finditer(re.escape(p.encode()), data):
        s = m.start()
        while s > 0 and data[s-1] != 0 and m.start() - s < 400: s -= 1
        if s in seen: continue
        seen.add(s)
        va = s + BASE
        txt = data[s:data.index(b'\0', s)][:60]
        refs = consts.get(va, []) + consts.get(m.start() + BASE, [])
        print(f'== {p!r}: str@0x{va:x} {txt!r} refs: ' + ', '.join(f'0x{r:x}(f@0x{func_of(r):x})' for r in refs))
