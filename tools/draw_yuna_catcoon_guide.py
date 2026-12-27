"""Compile Yuna's procedural DST-style 'How to Tame a Catcoon' book art."""

import math
from pathlib import Path
from tempfile import TemporaryDirectory
from PIL import Image

from dst_compiler import compile_png_to_tex_xml, compile_scml_build_dir, make_element
from yuna_ink import Ink, paper

NAME = "yuna_catcoon_guide"
OUTLINE = "#211416"

# Strict 3D isometric book basis on a 128x128 canvas:
# A = top-left of spine, U = width (left->right), V = height (top->bottom), H = thickness.
AX, AY = 36.0, 18.0
UX, UY = 64.0, 13.0
VX, VY = -17.0, 62.0
HX, HY = 4.0, 15.0


def pt(s: float, t: float, dz: float = 0.0):
    return (
        AX + UX * s + VX * t + HX * dz,
        AY + UY * s + VY * t + HY * dz,
    )


def poly_path(coords, close=True) -> str:
    head = f"M{coords[0][0]:.2f} {coords[0][1]:.2f}"
    rest = " ".join(f"L{x:.2f} {y:.2f}" for x, y in coords[1:])
    return f"{head} {rest}" + (" Z" if close else "")


def cover_oval_path(sc: float, tc: float, sr: float, tr: float, steps: int = 24) -> str:
    pts = []
    for i in range(steps):
        ang = (2.0 * math.pi * i) / steps
        pts.append(pt(sc + math.cos(ang) * sr, tc + math.sin(ang) * tr, 0.0))
    return poly_path(pts, close=True)


def draw_guide_hi() -> Image.Image:
    ink = Ink(128, 128)

    # 1. Back cover slab (visible bottom & right overhang beneath the pages).
    back_cover = [
        pt(0.0, 0.0, 0.72),
        pt(1.0, 0.0, 0.72),
        pt(1.0, 0.0, 1.00),
        pt(1.0, 1.0, 1.00),
        pt(0.0, 1.0, 1.00),
        pt(0.0, 1.0, 0.72),
    ]
    ink.path(poly_path(back_cover), "#4b2117", OUTLINE, 4.2)

    # 3. Recessed cream parchment page block (inset slightly inside cover lips).
    p_bot = [
        pt(0.04, 0.96, 0.06),
        pt(0.95, 0.96, 0.06),
        pt(0.95, 0.96, 0.78),
        pt(0.04, 0.96, 0.78),
    ]
    ink.path(poly_path(p_bot), "#efe0ba", OUTLINE, 3.2)

    p_right = [
        pt(0.95, 0.96, 0.06),
        pt(0.95, 0.05, 0.06),
        pt(0.95, 0.05, 0.78),
        pt(0.95, 0.96, 0.78),
    ]
    ink.path(poly_path(p_right), "#d1bc8e", OUTLINE, 3.2)

    # Parallel page-stack lines along bottom and right fore-edges.
    for dz in (0.30, 0.54):
        ink.path(poly_path([pt(0.08, 0.96, dz), pt(0.93, 0.96, dz)], close=False), None, "#967d56", 1.7)
        ink.path(poly_path([pt(0.95, 0.09, dz), pt(0.95, 0.94, dz)], close=False), None, "#846d49", 1.7)

    # 4. Crimson ribbon bookmark emerging neatly from between the bottom pages.
    bx, by = pt(0.42, 0.96, 0.44)
    bx2, by2 = pt(0.54, 0.96, 0.44)
    ribbon = [
        (bx, by),
        (bx2, by2),
        (bx2 - 4.0, by2 + 19.0),
        ((bx + bx2) * 0.5 - 3.5, by + 13.5),
        (bx - 4.0, by + 18.0),
    ]
    ink.path(poly_path(ribbon), "#b83b31", OUTLINE, 3.0)
    ink.path(
        poly_path([(bx + 2.0, by + 2.5), (bx + 4.2, by + 3.0), (bx + 1.0, by + 12.5), (bx - 1.0, by + 12.0)]),
        "#e06d5b", None, 0,
    )

    # 5. Rounded dark leather spine along the left edge (s = 0, dz = 0..1).
    s0, s1 = pt(0.0, 0.0, 0.0), pt(0.0, 1.0, 0.0)
    s2, s3 = pt(0.0, 1.0, 1.0), pt(0.0, 0.0, 0.92)
    spine_d = (
        f"M{s0[0]:.2f} {s0[1]:.2f} "
        f"L{s1[0]:.2f} {s1[1]:.2f} "
        f"Q{s1[0] - 5.5:.2f} {(s1[1] + s2[1]) * 0.5:.2f} {s2[0]:.2f} {s2[1]:.2f} "
        f"L{s3[0] - 3.0:.2f} {s3[1]:.2f} "
        f"Q{s0[0] - 4.5:.2f} {(s0[1] + s3[1]) * 0.5:.2f} {s0[0]:.2f} {s0[1]:.2f} Z"
    )
    ink.path(spine_d, "#522519", OUTLINE, 4.4)
    # Subtle spine binding ribs.
    for tr in (0.24, 0.52, 0.78):
        p0, p1 = pt(-0.04, tr, 0.10), pt(-0.04, tr, 0.88)
        ink.path(poly_path([p0, p1], close=False), None, "#7c3f2c", 2.0)

    # 6. Front leather cover (strict parallelogram).
    front = [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0)]
    ink.path(poly_path(front), "#8b452e", OUTLINE, 4.6)

    # Shaded hinge strip along the spine side + warm upper highlight + subtle DST corner hatching.
    hinge = [pt(0.0, 0.01), pt(0.13, 0.01), pt(0.13, 0.99), pt(0.0, 0.99)]
    ink.path(poly_path(hinge), "#5e2b1d", None, 0)
    ink.path(poly_path([pt(0.13, 0.02), pt(0.13, 0.98)], close=False), None, OUTLINE, 2.4)

    sheen = [pt(0.16, 0.05), pt(0.92, 0.05), pt(0.70, 0.24), pt(0.16, 0.28)]
    ink.path(poly_path(sheen), "#a75c40", None, 0)

    # Hand-inked hatching near the lower-right cover edge.
    for i in range(5):
        t0 = 0.68 + i * 0.055
        ink.path(poly_path([pt(0.76 + i * 0.02, t0), pt(0.92, t0 - 0.07)], close=False), None, "#562519", 1.8)

    # Re-stroke front cover perimeter cleanly on top of hinge/sheen.
    ink.path(poly_path(front), None, OUTLINE, 4.6)

    # Debossed inner gold-trimmed frame (parallel to all 4 cover edges).
    inner = [pt(0.19, 0.10), pt(0.90, 0.10), pt(0.90, 0.90), pt(0.19, 0.90)]
    ink.path(poly_path(inner), None, "#471e14", 2.4)
    inner_gold = [pt(0.21, 0.12), pt(0.88, 0.12), pt(0.88, 0.88), pt(0.21, 0.88)]
    ink.path(poly_path(inner_gold), None, "#c99543", 1.5)

    # Two tidy brass corner clasps on the outer corners (top-right and bottom-right).
    for corner in (
        [pt(0.81, 0.0), pt(1.0, 0.0), pt(1.0, 0.19), pt(0.89, 0.19), pt(0.89, 0.09), pt(0.81, 0.09)],
        [pt(0.81, 1.0), pt(1.0, 1.0), pt(1.0, 0.81), pt(0.89, 0.81), pt(0.89, 0.91), pt(0.81, 0.91)],
    ):
        ink.path(poly_path(corner), "#e0ab4b", OUTLINE, 2.6)

    # 7. Golden Catcoon pawprint emblem lying flat in cover-plane perspective!
    # Main central pad (centered at s=0.55, t=0.58)
    ink.path(cover_oval_path(0.55, 0.59, 0.14, 0.13), "#e8b652", OUTLINE, 2.8)
    ink.path(cover_oval_path(0.53, 0.56, 0.06, 0.05), "#ffebb0", None, 0)
    # 4 arched toe beans above the main pad
    toes = (
        (0.36, 0.45, 0.062, 0.072),
        (0.48, 0.35, 0.062, 0.076),
        (0.62, 0.35, 0.062, 0.076),
        (0.73, 0.45, 0.062, 0.072),
    )
    for sc, tc, sr, tr in toes:
        ink.path(cover_oval_path(sc, tc, sr, tr), "#e8b652", OUTLINE, 2.5)
        ink.path(cover_oval_path(sc - 0.015, tc - 0.018, sr * 0.42, tr * 0.40), "#ffebb0", None, 0)

    return paper(ink.finish())


def main():
    mod = Path(__file__).resolve().parents[1] / "yuna_nekomimi"
    hi = draw_guide_hi()
    icon64 = hi.resize((64, 64), Image.Resampling.LANCZOS)

    out = Path(__file__).resolve().parent / "sprites_catcoon"
    out.mkdir(exist_ok=True)
    # Clean preview showing 128x128 art + 64x64 actual icon side by side.
    preview = Image.new("RGBA", (240, 152), "#e8d4b0")
    preview.alpha_composite(hi, (16, 12))
    preview.alpha_composite(icon64, (160, 44))
    preview.save(out / "guide.png")

    with TemporaryDirectory(prefix="yuna-guide-") as scratch:
        folder = Path(scratch)
        png = folder / f"{NAME}.png"
        icon64.save(png)
        compile_png_to_tex_xml(str(png), str(mod / "images" / "inventoryimages" / f"{NAME}.tex"))
        scml = folder / f"{NAME}.scml"
        scml.write_text(
            f'<spriter_data><folder id="0" name="guide"><file id="0" name="{NAME}.png" '
            'width="64" height="64" pivot_x="0.5" pivot_y="0.5"/></folder>'
            '</spriter_data>',
            encoding="utf-8",
        )
        anims = [
            {"name": "idle", "bank": NAME, "facing": 255, "fps": 30, "frames": [
                {"bbox": (0, -20, 66, 66), "events": [],
                 "elements": [make_element("guide", 0, 0, -20)]}
            ]},
        ]
        compile_scml_build_dir(str(scml), str(folder), NAME, str(mod / "anim" / f"{NAME}.zip"),
                               extra_anims=anims)
    print(f"[OK] Regenerated {NAME}.tex/.xml, anim/{NAME}.zip, and guide.png")


if __name__ == "__main__":
    main()
