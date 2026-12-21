"""Compile seamless room silhouettes and the private black backdrop."""
from itertools import product
from pathlib import Path
from random import Random
from zipfile import ZipFile, ZIP_DEFLATED

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from dst_compiler import (build_ktex_bytes, make_element, pack_sprites_into_atlases,
                          serialize_anim_bin, serialize_build_bin)

NAME = "yuna_burrow_floor"
ROOT = Path(__file__).resolve().parents[1]
DARK = (0, 0, 0, 255)
DIRECTIONS = ((1, 0), (0, 1), (-1, 0), (0, -1))
SIZE, SCALE = 624, 24
CENTER = SIZE // 2


def footprints():
    """The same clockwise alcoves and optional side cells as Layout.Make."""
    for first in range(4):
        for count in (2, 3):
            for digits in product(range(3), repeat=count):
                cells = set(product(range(-1, 2), repeat=2))
                for i, side in enumerate(digits):
                    x, y = DIRECTIONS[(first + i) % 4]
                    cells.add((2*x, 2*y))
                    if side:
                        s = -1 if side == 1 else 1
                        cells.add((2*x+s*y, 2*y+s*x))
                yield f"den_{first+1}_" + "".join(map(str, digits)), tuple(sorted(cells))


def transforms(cells):
    """Rotations and reflections reuse the same compiled drawing."""
    for sign in (1, -1):
        pts = [(x*sign, y) for x, y in cells]
        for quarter in range(4):
            yield tuple(sorted(pts)), (sign, quarter * 90)
            pts = [(-y, x) for x, y in pts]


def contour(cells):
    for x, y in cells:
        for dx, dy in DIRECTIONS:
            if (x+dx, y+dy) not in cells:
                yield 4*x+2*dx, 4*y+2*dy, dx, dy


def cutaway(cells, seed):
    # One distance field for the union of the walkable cells. Only the
    # external contour casts shadows, including inside concave corners.
    rng = Random(2291+seed)
    f = rng.uniform
    noise = np.random.default_rng(7201+seed)
    def field(n):
        small = noise.normal(0, 1, (n, n)).astype("float32")
        return np.asarray(Image.fromarray(small).resize((SIZE, SIZE), Image.Resampling.BICUBIC))
    yy, xx = np.mgrid[:SIZE, :SIZE].astype("float32")
    x, y = (xx+.5-CENTER)/SCALE, (yy+.5-CENTER)/SCALE
    dist = np.full_like(x, 100)
    inside = np.zeros_like(x, dtype=bool)
    for u,v in cells:
        inside |= (abs(x-4*u) < 2) & (abs(y-4*v) < 2)
    edges = list(contour(cells))
    for u,v,dx,dy in edges:
        ex = np.maximum(abs(x-u)-2*abs(dy),0)
        ey = np.maximum(abs(y-v)-2*abs(dx),0)
        np.minimum(dist, ex*ex + ey*ey, out=dist)
    dist = np.sqrt(dist)*np.where(inside, -1, 1)
    # Soften the square tile corners without shifting the collision boundary.
    smooth = Image.fromarray(np.uint8(np.clip(dist*15 + 128,0,255))).filter(ImageFilter.GaussianBlur(8))
    dist = (np.asarray(smooth,dtype=float)-127.5)/15
    broad, medium, grain = field(8), field(29), field(125)
    d = dist + .11*medium + .04*grain + .018*field(400)
    profile = [
        (-8,(156,123,89)), (-3,(151,116,83)),(-1.5,(143,107,78)),
        (-.55,(121,86,62)), (-.12,(90,61,48)), (.01,(49,31,29)),
        (.10,(31,21,23)), (.17,(70,44,35)),(.46,(83,52,39)),
        (.72,(46,30,27)),(.79,(30,21,23)),(.85,(59,38,34)),
        (1.3,(45,29,28)),(1.42,(22,16,19)),(1.5,(37,25,26)),
        (2.25,(16,12,16)),(2.66,DARK[:3])]
    levels, colours = zip(*profile)
    speckle = 6*broad + 4*medium + 3*grain + noise.normal(0,3.4,x.shape)
    tone = speckle*np.clip((2.4-d)/2.8,0,1)
    rgb = np.stack([np.interp(d,levels,ch)+tone for ch in zip(*colours)],axis=-1)
    img = Image.fromarray(np.uint8(np.clip(rgb,0,255))).convert("RGBA")
    pen = ImageDraw.Draw(img,"RGBA")
    # Weathered soil and occasional pebbles. No stamp repeats on a tile grid.
    for _ in range(1780):
        u, v = rng.randrange(SIZE), rng.randrange(SIZE)
        if d[v,u] > -.38: continue
        length = f(1,6)
        col = rng.choice(("#815c45","#74533f","#a47b54","#b18b60"))
        pen.line([(u-length,v+f(-1,2)),(u,v),(u+length*.6,v-1)],col,1)
        if rng.random()<.065:
            r = f(1.4,4.6)
            p = [(u-r,v),(u-r*.3,v-r*.65),(u+r*.6,v-r*.45),(u+r,v+r*.35),(u-r*.45,v+r*.65)]
            pen.polygon(p,"#805940","#49312a")
            pen.line(p[:3],"#cda36e",1)
    # Short cross-hatched clods, crooked rootlets and pale strata along
    # exposed rock only. Coordinates along the edge are tangent, then normal.
    for u,v,dx,dy in edges:
        def pt(t,h):
            return (CENTER+SCALE*(u+t*dy+h*dx), CENTER+SCALE*(v-t*dx+h*dy))
        for j in range(11):
            t = -1.95+j*.365+f(0,.17)
            h = f(.20,1.2)
            width = f(.17,.42)
            path = [pt(t-width,h+.07),pt(t-width*.62,h-.11),pt(t+.05,h-.15),
                    pt(t+width,h),pt(t+width*.64,h+.27),pt(t-.02,h+.34)]
            pen.polygon(path, rng.choice(("#4f332d","#5c3a2d","#432c27","#352729")), "#1e1518")
            pen.line(path[:4],"#83604a",1)
            for _ in range(3):
                k = t + f(-.1,.15)
                pen.line([pt(k,h+.18),pt(k+.06,h+.4)], "#21161b", 1)
        for j in range(rng.randint(1,3)):
            t = f(-1.52,1.52)
            tilt = f(-.1,.1)
            path = [pt(t+tilt*i+f(-.1,.1),1.66-i*.28) for i in range(9)]
            for i in range(8):
                w = max(1,int((8-i)*.85))
                pen.line(path[i:i+2], "#170f13", w+2)
                pen.line(path[i:i+2], "#936448" if i<6 else "#744b35", w)
                if i in (3,5):
                    pen.line([path[i],pt(t+tilt*i+.18,1.49-i*.28),
                              pt(t+tilt*i+.39,1.35-i*.28)],"#281b1c",2)
    # The outline follows the dirt, never the square containing the sprite.
    # Fade roots as well as soil. Transparent padding keeps mip levels clean.
    fade = np.clip((2.45 - d) / 1.26, 0, 1)
    margin = np.minimum.reduce((xx, yy, SIZE - 1 - xx, SIZE - 1 - yy))
    fade = np.minimum(fade, np.clip((margin - 12) / 20, 0, 1))
    fade = fade * fade * (3 - 2 * fade)
    img.putalpha(Image.fromarray(np.uint8(255 * fade)))
    assert min(img.getbbox()[:2]) >= 12
    assert max(img.getbbox()[2:]) <= SIZE - 12
    return img


def bank_for(clip):
    """Match Layout.Make. Each group fits on one 2048-square texture."""
    digits = clip.rsplit("_", 1)[1]
    if len(digits) == 2:
        return NAME
    return NAME + ("_b" if digits[1] == "0" else "_c")


def compile_bank(bank, shapes, expected):
    frames, anims, drawings = [], [], {}

    def sprite(img):
        idx = len(frames)
        frames.append(dict(symbol="soil", framenum=idx, image=img, w=img.width,
                           h=img.height, x=0, y=0, duration=1))
        return idx

    def clip(name, index, span, sign=1, angle=0):
        size = 150 * span
        scale = size / frames[index]["w"]
        element = make_element("soil", index, 0, 0, angle_deg=angle, sx=scale*sign, sy=scale)
        anims.append(dict(name=name, facing=255, bank=bank, fps=30, frames=[
            dict(bbox=(0, 0, size, size), events=[], elements=[element])]))

    if bank == NAME:
        clip("dark", sprite(Image.new("RGBA", (96, 96), DARK)), 224)
    for name, cells in footprints():
        if bank_for(name) != bank:
            continue
        canonical = min(shape for shape, _ in transforms(cells))
        if canonical not in drawings:
            img = cutaway(canonical, shapes[canonical])
            if shapes[canonical] == 12:
                preview = Image.alpha_composite(Image.new("RGBA", img.size, DARK), img)
                preview.resize((936, 936), Image.Resampling.LANCZOS).save(ROOT/"tools"/"yuna_burrow_floor.png")
            drawings[canonical] = sprite(img)
        sign, angle = next(t for shape, t in transforms(canonical) if shape == cells)
        clip(name, drawings[canonical], SIZE/SCALE, sign, angle)
    assert len(drawings) == expected
    atlases = pack_sprites_into_atlases(frames, max_size=2048, pad=8)
    assert len(atlases) == 1 and all(frame["atlas_idx"] == 0 for frame in frames)
    with ZipFile(ROOT/"yuna_nekomimi"/"anim"/f"{bank}.zip", "w", ZIP_DEFLATED) as output:
        output.writestr("anim.bin", serialize_anim_bin(anims))
        output.writestr("build.bin", serialize_build_bin(bank, {"soil": frames}, 1))
        output.writestr("atlas-0.tex", build_ktex_bytes(atlases[0], premultiply=True)[0])
    print(bank, len(drawings), "drawings,", len(anims), "clips")
    return len(anims)


def main():
    # Keep each room's original decoration seed across texture groups.
    shapes = {}
    for _, cells in footprints():
        shapes.setdefault(min(shape for shape, _ in transforms(cells)), len(shapes))
    total = 0
    for suffix, count in [("", 6), ("_b", 6), ("_c", 9)]:
        total += compile_bank(NAME + suffix, shapes, count)
    assert len(shapes) == 21 and total == 145


if __name__ == "__main__":
    main()
