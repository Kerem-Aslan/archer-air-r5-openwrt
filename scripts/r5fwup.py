#!/usr/bin/env python3
"""
R5 "fwup" container tool (offline). Re-implements what the Archer Air R5 1.2.2
/usr/bin/nvrammanager checks in `-c` mode (from static analysis, see
notes/upgrade-findings.md) and builds non-"Cloud" images the same way as
OpenWrt's scripts/mercusys-fwup.py.

  build    : r5fwup.py build --ubi U --support-bin S --softver-bin V [--fw-type Proud] -o OUT
  validate : r5fwup.py validate FILE [--special-id 45550000]

Nothing here talks to a device.
"""
import argparse, hashlib, re, struct, sys

SALT = bytes.fromhex("7a2b15ed9b98596de504ab44ac2a9f4e")
HDR_LEN, REC_LEN = 0x1014, 0x2c
MIN_EXCL, MAX_INCL = 0x1813, 0x3701814
PEB, SLOT = 0x20000, 0x2a00000
R5 = "{product_name:Archer Air R5,product_ver:1.0.0,special_id:%s}"


def record(name, base, nxt, size):
    return name.ljust(0x20, b"\0") + struct.pack(">III", base, nxt, size)


def build(ubi, sections, fw_type):
    payload = b""
    for i, (name, data) in enumerate(sections):
        base = len(payload) + REC_LEN
        nxt = 0 if i == len(sections) - 1 else base + len(data)
        payload += record(name, base, nxt, len(data)) + data
    img = bytearray(HDR_LEN) + payload + ubi
    t = b"fw-type:" + fw_type
    img[0x14:0x14 + len(t)] = t
    struct.pack_into(">I", img, 0, len(img))
    img[4:0x14] = SALT
    img[4:0x14] = hashlib.md5(bytes(img[4:])).digest()   # == MD5(salt || img[0x14:])
    return bytes(img)


def validate(d, special_id):
    ok = True
    def chk(cond, msg):
        nonlocal ok
        print(("  [OK]   " if cond else "  [FAIL] ") + msg)
        ok &= bool(cond)
    hdr_len = struct.unpack(">I", d[:4])[0]
    chk(MIN_EXCL < len(d) <= MAX_INCL and MIN_EXCL < hdr_len <= MAX_INCL and len(d) >= hdr_len,
        f"length: file=0x{len(d):x} hdr=0x{hdr_len:x} in (0x{MIN_EXCL:x},0x{MAX_INCL:x}]")
    m = re.match(rb'fw-type:([^"\t\r\n\0]{0,255})', d[0x14:0x14 + 0x110])
    fwt = m.group(1).decode("latin1") if m else None
    print(f"  fw-type = {fwt!r}")
    if fwt == "Cloud":
        chk(False, "fw-type is 'Cloud' -> RSA path; this tool only validates the MD5 path")
    else:
        md5 = hashlib.md5(SALT + d[0x14:hdr_len]).digest()
        chk(md5 == d[4:0x14], f"salted MD5 @0x04 ({d[4:0x14].hex()})")
    # partition record chain at 0x1014
    off, recs = 0, {}
    last = None
    for _ in range(16):
        p = HDR_LEN + off
        name = d[p:p + 0x20].split(b"\0")[0].decode("latin1")
        base, nxt, size = struct.unpack(">III", d[p + 0x20:p + 0x2c])
        recs[name] = d[HDR_LEN + base:HDR_LEN + base + size]
        last = (base, size)
        print(f"  record {name!r}: base=0x{base:x} next=0x{nxt:x} size=0x{size:x}")
        if nxt == 0:
            break
        off = nxt
    sl = recs.get("support-list", b"").decode("latin1")
    chk(R5 % special_id in sl, f"support-list contains special_id {special_id}")
    sv = re.search(r"soft_ver:(\d+)\.(\d+)\.(\d+)", recs.get("soft-version", b"").decode("latin1"))
    chk(sv is not None, f"soft-version parses: {sv.group(0) if sv else None}")
    ubi_off = HDR_LEN + last[0] + last[1]
    ubi_len = hdr_len - ubi_off
    chk(d[ubi_off:ubi_off + 4] == b"UBI#", f"UBI# at 0x{ubi_off:x}")
    chk(ubi_len % PEB == 0, f"UBI length 0x{ubi_len:x} is a multiple of PEB 0x{PEB:x}")
    chk(ubi_len <= SLOT, f"UBI length fits slot (<= 0x{SLOT:x})")
    return ok, ubi_off, ubi_len


def main():
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest="cmd", required=True)
    b = sp.add_parser("build")
    b.add_argument("--ubi", required=True)
    b.add_argument("--support-bin", required=True)
    b.add_argument("--softver-bin", required=True)
    b.add_argument("--fw-type", default="Proud")
    b.add_argument("-o", required=True)
    v = sp.add_parser("validate")
    v.add_argument("file")
    v.add_argument("--special-id", default="45550000")
    v.add_argument("--extract-ubi")
    a = ap.parse_args()
    if a.cmd == "build":
        if a.fw_type == "Cloud":
            sys.exit("refusing fw-type Cloud")
        ubi = open(a.ubi, "rb").read()
        img = build(ubi, [(b"support-list", open(a.support_bin, "rb").read()),
                          (b"soft-version", open(a.softver_bin, "rb").read())], a.fw_type.encode())
        open(a.o, "wb").write(img)
        print(f"wrote {a.o} ({len(img)} bytes)")
    else:
        d = open(a.file, "rb").read()
        print(f"== {a.file}")
        ok, uo, ul = validate(d, a.special_id)
        if a.extract_ubi:
            open(a.extract_ubi, "wb").write(d[uo:uo + ul])
        print("RESULT:", "PASS" if ok else "FAIL")
        sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
