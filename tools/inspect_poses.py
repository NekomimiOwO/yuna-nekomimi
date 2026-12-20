import zipfile
import struct
from pathlib import Path

template = Path(__file__).resolve().parents[2] / "dummy_template"
z = zipfile.ZipFile(template / "anim" / "esctemplate.zip")
a = z.read("anim.bin")
pos = 24
nlen = struct.unpack("<I", a[pos:pos+4])[0]
pos += 4 + nlen + 13
f0_pos = pos
for f in range(40):
    x, y, w, h, nev = struct.unpack("<ffffI", a[pos:pos+20])
    pos += 20 + nev * 4
    nel = struct.unpack("<I", a[pos:pos+4])[0]
    pos += 4 + nel * 40
num_hashes = struct.unpack("<I", a[pos:pos+4])[0]
pos += 4
hashes = {}
for _ in range(num_hashes):
    h, slen = struct.unpack("<II", a[pos:pos+8])
    pos += 8
    hashes[h] = a[pos:pos+slen].decode("ascii")
    pos += slen

pos = f0_pos + 20
nel = struct.unpack("<I", a[pos:pos+4])[0]
pos += 4
down_els, up_els, side_els = [], [], []
for i in range(nel):
    sh, fn, lh, ma, mb, mc, md, tx, ty, tz = struct.unpack("<IIIfffffff", a[pos+i*40:pos+(i+1)*40])
    sym = hashes[sh]
    lay = hashes[lh]
    if tx < -180:
        down_els.append((i, sym, fn, lay, ma, mb, mc, md, tx + 324.6, ty, tz))
    elif tx > 180:
        side_els.append((i, sym, fn, lay, ma, mb, mc, md, tx - 363.0, ty, tz))
    else:
        up_els.append((i, sym, fn, lay, ma, mb, mc, md, tx + 2.9, ty, tz))

print("=== DOWN POSE ===")
for e in down_els:
    print(f"  {e[1]:15s} f={e[2]:2d} lay={e[3]:18s} pos=({e[8]:6.1f},{e[9]:6.1f}) mat=({e[4]:5.2f},{e[5]:5.2f},{e[6]:5.2f},{e[7]:5.2f}) z={e[10]:5.2f}")
print("=== SIDE POSE ===")
for e in side_els:
    print(f"  {e[1]:15s} f={e[2]:2d} lay={e[3]:18s} pos=({e[8]:6.1f},{e[9]:6.1f}) mat=({e[4]:5.2f},{e[5]:5.2f},{e[6]:5.2f},{e[7]:5.2f}) z={e[10]:5.2f}")
print("=== UP POSE ===")
for e in up_els:
    print(f"  {e[1]:15s} f={e[2]:2d} lay={e[3]:18s} pos=({e[8]:6.1f},{e[9]:6.1f}) mat=({e[4]:5.2f},{e[5]:5.2f},{e[6]:5.2f},{e[7]:5.2f}) z={e[10]:5.2f}")
