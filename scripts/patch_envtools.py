# Add TP-Link Archer Air R5 v1 to the qualcommax ipq50xx uboot-envtools board list (same env as AX55 v1)
import sys
p = sys.argv[1]
s = open(p).read()
old = "tplink,archer-ax55-v1|" + "\\" + "\n"
new = "tplink,archer-air-r5-v1|" + "\\" + "\n" + old
if "archer-air-r5" not in s:
    assert s.count(old) == 1, "anchor not found"
    s = s.replace(old, new)
    open(p, "w").write(s)
print("envtools:", "OK" if "tplink,archer-air-r5-v1|" in open(p).read() else "FAIL")
