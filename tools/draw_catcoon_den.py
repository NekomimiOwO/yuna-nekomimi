"""Compile the Catcoon's mossy hollow trunk as one continuous floor decal."""
from math import cos, pi, sin
from pathlib import Path
from random import Random
from zipfile import ZIP_DEFLATED, ZipFile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from draw_yuna_burrow import contour
from dst_compiler import (
    build_ktex_bytes,
    make_element,
    pack_sprites_into_atlases,
    serialize_anim_bin,
    serialize_build_bin,
)

ROOT = Path(__file__).resolve().parents[1]
BANK = "yuna_catcoon_floor"
CELLS = tuple((x, z) for x in range(-1, 2) for z in range(-1, 2) if x != -1 or z == 0)
SIZE, SCALE = 480, 26
CENTER = SIZE / 2
SPAN = SIZE / SCALE


def draw_floor():
    rng = Random(68319)
    noise = np.random.default_rng(68319)
    yy, xx = np.mgrid[:SIZE, :SIZE].astype("float32")
    x, z = (xx + .5 - CENTER) / SCALE, (yy + .5 - CENTER) / SCALE
    edges = list(contour(CELLS))
    distance = np.full_like(x, 100)
    inside = np.zeros_like(x, dtype=bool)
    for u, v in CELLS:
        inside |= (abs(x - 4*u) < 2) & (abs(z - 4*v) < 2)
    for u, v, dx, dz in edges:
        du = np.maximum(abs(x-u) - 2*abs(dz), 0)
        dv = np.maximum(abs(z-v) - 2*abs(dx), 0)
        np.minimum(distance, du*du + dv*dv, out=distance)
    distance = np.sqrt(distance) * np.where(inside, -1, 1)
    blurred = Image.fromarray(np.uint8(np.clip(128 + distance*17, 0, 255)))
    edge = (np.asarray(blurred.filter(ImageFilter.GaussianBlur(10)), dtype=float)-128)/17

    def field(n):
        coarse = Image.fromarray(noise.normal(0, 1, (n, n)).astype("float32"))
        return np.asarray(coarse.resize((SIZE, SIZE), Image.Resampling.BICUBIC))

    broad, grain, fine = field(9), field(26), field(110)
    edge += grain*.095 + fine*.035
    levels = (-6, -2.8, -1.25, -.52, -.20, .04, .34, .48, .72, 1.25, 1.84, 2.4)
    palette = (
        (148, 133, 87), (145, 129, 82), (116, 113, 67), (82, 98, 55),
        (113, 85, 51), (60, 42, 30), (91, 62, 40), (116, 77, 44),
        (62, 46, 32), (44, 36, 24), (25, 24, 17), (8, 9, 7),
    )
    # Uneven green patches over wood, with thin curved growth rings.
    moss = np.clip((.58*broad + .42*grain + .18*fine + .22) * .85, 0, 1)
    moss *= np.clip((-edge-.16)*2.2, 0, 1)
    radius = np.sqrt((x+.62)**2 + ((z-.15)*1.13)**2)
    rings = np.maximum(0, np.cos(14*radius + .83*broad + .28*grain))**8
    rings *= (4 + 16*np.clip(1.24 + .79*edge, 0, 1)) * (1-.72*moss)
    rgb = np.stack([np.interp(edge, levels, channel) for channel in zip(*palette)], axis=-1)
    rgb += moss[...,None] * np.array((-36, 9, -26))
    rgb += (4*broad + 3*grain + 2*fine - rings)[...,None]
    img = Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).convert("RGBA")
    pen = ImageDraw.Draw(img)
    leaf_colours = ("#828f4a", "#667c46", "#506c46", "#9a984b", "#667541")
    for _ in range(690):
        u, v = rng.randrange(12, SIZE-12), rng.randrange(12, SIZE-12)
        if edge[v,u] > -.31 or (edge[v,u] < -2 and rng.random() < .88):
            continue
        a = rng.uniform(0, 2*pi)
        length = rng.uniform(2.5, 8.8)
        w = length*rng.uniform(.29,.42)
        dx, dz = cos(a), sin(a)
        tip = (u+dx*length, v+dz*length)
        leaf = [(u,v), (u+dx*length*.40-dz*w,v+dz*length*.4+dx*w), tip,
                (u+dx*length*.61+dz*w*.88,v+dz*length*.61-dx*w*.88)]
        pen.polygon(leaf, rng.choice(leaf_colours), "#313f27")
        if length > 6:
            pen.line([(u,v), (u+dx*length*.73,v+dz*length*.73)], "#acaa65")
    # Ink seams and fine knots on the exposed bark lip.
    for u,v,dx,dz in edges:
        def pt(t,h):
            return (CENTER+SCALE*(u+t*dz+h*dx),CENTER+SCALE*(v-t*dx+h*dz))
        for j in range(7):
            t = -1.91+j*.59+rng.uniform(-.11,.17)
            coords = [pt(t+.075*sin(i*.91+j), .11+i*.19) for i in range(7)]
            pen.line(coords, "#241b16", 3)
            pen.line(coords[1:-1], "#7e5a36", 1)
        for j in range(2):
            t = rng.uniform(-1.65,1.65)
            pen.line([pt(t-.6,.57),pt(t-.23,.44),pt(t,.49),pt(t+.68,.6)], "#b08555", 1)
    fade = np.clip((2.43-edge)/1.22, 0, 1)
    margin = np.minimum.reduce((xx, yy, SIZE - 1 - xx, SIZE - 1 - yy))
    fade = np.minimum(fade, np.clip((margin-9)/13, 0, 1))
    img.putalpha(Image.fromarray(np.uint8(fade*fade*(3-2*fade)*255)))
    return img


def main():
    img = draw_floor()
    frames = [dict(symbol="wood", framenum=0, image=img, w=SIZE, h=SIZE,
                   x=0, y=0, duration=1)]
    clips = []
    scale = 150*SPAN/SIZE
    for side in range(4):
        element = make_element("wood", 0, 0, 0, angle_deg=side*90, sx=scale, sy=scale)
        clips.append(dict(name=f"stump_{side+1}", facing=255, bank=BANK, fps=30,
                          frames=[dict(bbox=(0,0,150*SPAN,150*SPAN), events=[], elements=[element])]))
    atlases = pack_sprites_into_atlases(frames, max_size=1024, pad=8)
    assert len(atlases) == 1
    with ZipFile(ROOT/"yuna_nekomimi"/"anim"/f"{BANK}.zip", "w", ZIP_DEFLATED) as z:
        z.writestr("anim.bin", serialize_anim_bin(clips))
        z.writestr("build.bin", serialize_build_bin(BANK, {"wood": frames}, 1))
        z.writestr("atlas-0.tex", build_ktex_bytes(atlases[0], premultiply=True)[0])


if __name__ == "__main__":
    main()
