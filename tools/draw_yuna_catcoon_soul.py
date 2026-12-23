"""Draw and compile the original Catcoon spirit and soul fragment."""

import math
from pathlib import Path
from tempfile import TemporaryDirectory
from xml.etree.ElementTree import Element, SubElement, ElementTree

from PIL import Image, ImageDraw, ImageFont
from dst_compiler import compile_png_to_tex_xml, compile_scml_build_dir, make_element
from yuna_ink import Ink, paper

BANK = "yuna_catcoon_soul"
FRAGMENT = "yuna_catcoon_fragment"


def draw_fragment():
    ink = Ink(64, 64)
    line, shade, plum = "#170f17", "#3e2841", "#764b68"
    lilac, glow = "#b3839a", "#fff0c6"
    # A ragged, wind-blown flame enclosing a miniature feline spirit.
    ink.path("M21 56 Q9 51 10 39 L7 41 Q7 35 15 27 Q20 21 16 15 "
             "Q24 17 24 25 C31 18 23 8 44 4 Q35 11 39 17 Q43 24 40 28 "
             "L47 22 L47 29 L51 26 Q50 34 54 39 L51 38 Q56 53 38 58 "
             "L39 60 Q28 60 21 56 Z", shade, line, 2.6)
    ink.path("M11 37 L18 27 L20 22 L22 30 Q33 22 31 15 L36 10 "
             "Q33 14 38 22 L37 33 L45 26 L45 34 L48 31 L49 44 "
             "Q46 56 30 57 L21 54 L26 55 L14 47 L17 47 L14 36 Z", plum, None)
    ink.path("M14 40 L20 28 L20 34 L27 29 L25 36 L36 23 L34 33 L42 30 "
             "L43 39 L46 36 Q49 45 43 50 L44 46 L39 53 L30 55 L20 51 Z", lilac, None)
    ink.path("M32 21 L31 26 L28 29 Z", "#f4d7b9", None)
    ink.path("M18 41 L19 32 L26 37 Q30 35 34 36 L41 30 L41 39 L45 43 "
             "L42 43 L44 46 L38 49 L39 50 Q28 55 21 49 L22 48 L16 45 L19 44 Z",
             glow, line, 1.8)
    ink.path("M19 45 L24 46 L23 48 Q31 51 39 47 L36 50 L29 51 L22 48 Z", "#daab92", None)
    ink.path("M22 40 Q27 40 27 45 Q22 45 22 40 Z", line, None)
    ink.path("M33 44 Q33 40 38 39 Q38 44 33 44 Z", line, None)
    ink.path("M29 45 L32 45 L30 47 Z", shade, None)
    ink.hatch(14, 43, 3, 1.6, 2, 5, shade)
    ink.hatch(49, 39, 3, 1.2, -2, 6, shade)
    ink.path("M49 16 L53 9 L54 15 L49 20 Z", lilac, line, 1.6)
    ink.path("M9 26 L7 21 L11 23 L11 27 Z", glow, line, 1.4)
    ink.path("M55 49 L58 44 L58 49 L55 52 Z", lilac, line, 1.3)
    return paper(ink.finish())


def draw_spirit():
    ink = Ink(112, 112)
    line, dark, grey = "#190f14", "#3b333c", "#72616a"
    shadow, fur, light = "#859993", "#c4d2bf", "#fff0cf"
    # A plume of alternating rings with a hooked tip and broken tufts.
    ink.path("M53 77 Q59 64 75 57 C92 47 98 35 86 29 L88 34 L80 29 "
             "L75 35 C72 19 84 9 98 17 L97 13 Q108 18 107 35 "
             "L108 32 Q107 50 102 56 L107 54 Q99 70 88 74 L94 74 "
             "Q72 88 53 77 Z", dark, line, 3)
    ink.path("M76 29 Q77 14 92 17 L88 18 L97 20 L94 21 Q101 24 100 32 "
             "Q94 26 85 26 L87 30 L80 27 Z", grey, None)
    ink.path("M93 36 L99 34 L98 37 L105 32 L105 41 L101 47 Q98 44 95 45 L96 43 L90 43 Z",
             fur, line, 1.4)
    ink.path("M81 54 L87 55 L86 52 Q94 54 98 60 L90 68 L90 65 L84 71 "
             "Q84 64 75 61 Z", fur, line, 1.5)
    ink.path("M96 42 L102 38 L100 44 Z", shadow, None)
    ink.hatch(88, 56, 4, 1.9, -3, 6, grey)
    ink.hatch(90, 18, 4, 2, -3, 4, dark)
    # The chest dissolves into a small curling wisp.
    ink.path("M25 54 L66 51 Q82 63 73 76 L79 73 Q74 85 57 88 "
             "Q42 92 51 97 L58 95 Q52 106 40 100 L41 104 Q30 98 35 88 "
             "Q22 86 20 76 L24 78 Z", shadow, line, 2.8)
    ink.path("M27 63 L64 65 Q73 77 50 82 L55 83 Q35 88 42 98 "
             "Q35 95 38 84 L35 86 L30 78 Z", fur, None)
    ink.path("M39 69 L42 76 L45 73 L47 81 L54 74 L57 77 L61 68 Z", light, None)
    ink.path("M25 68 L35 70 L35 79 L33 83 L28 83 L25 81 L24 78 Z", fur, line, 2)
    ink.path("M66 67 L56 69 L56 78 L58 82 L63 82 L66 80 L67 77 Z", fur, line, 2)
    for x, y in ((28, 82), (32, 82), (59, 81), (63, 81)):
        ink.path(f"M{x-1} {y} L{x} {y-4} L{x+1} {y} Z", dark, None)
    # Wide ears, uneven cheek ruff and a dark, brush-cut mask.
    ink.path("M16 45 Q8 35 9 17 L12 20 L12 14 Q25 16 34 27 "
             "L42 25 L39 21 L50 25 L48 19 L57 25 L59 24 L57 28 "
             "Q67 17 80 17 L79 21 L83 19 Q83 33 75 44 "
             "L84 53 L78 52 L84 59 L75 59 L80 63 L65 66 L68 69 "
             "L52 71 L45 75 L38 71 L22 68 L25 65 L10 62 L15 59 "
             "L5 58 L13 52 L7 53 Z", fur, line, 3.2)
    ink.path("M14 21 L30 30 L23 32 L24 35 L17 40 Z", dark, line, 1.5)
    ink.path("M16 25 L25 30 L20 30 L21 34 Z", "#b68e87", None)
    ink.path("M63 31 Q70 24 77 23 L73 40 L68 35 L69 33 Z", dark, line, 1.4)
    ink.path("M68 31 L75 26 L72 34 Z", "#bb958d", None)
    ink.path("M16 51 L11 57 L19 55 L15 60 L31 62 L28 65 L43 69 L48 69 "
             "L62 65 L60 63 L75 61 L72 57 L79 58 L72 51 L66 53 L43 55 Z", shadow, None)
    ink.path("M27 36 L37 29 L36 33 L46 27 L44 31 L53 28 L61 35 "
             "L54 33 L48 41 L45 37 L41 43 L34 34 Z", light, None)
    ink.path("M15 48 L23 40 L21 37 Q34 35 44 46 Q53 36 67 37 L64 40 "
             "L76 49 L70 48 L75 54 L66 52 L69 56 L59 55 L56 59 L46 54 "
             "L35 60 L32 56 L22 57 L25 54 L15 55 L21 49 Z", dark, line, 1.5)
    ink.path("M24 48 Q31 38 38 49 Q31 45 24 50 Z", light, None)
    ink.path("M51 48 Q57 37 65 48 Q58 44 51 50 Z", light, None)
    ink.path("M28 61 Q32 55 39 55 L44 50 L50 54 Q58 54 62 61 L57 60 "
             "L59 63 L48 67 L45 70 L37 66 L31 63 L34 61 Z", light, None)
    ink.path("M39 56 Q44 53 50 55 L45 60 Z", line, line, 1.2)
    ink.path("M37 61 Q41 65 45 59 Q48 64 53 60", None, line, 1.6)
    ink.hatch(27, 58, 3, 2, -3, 4, grey)
    ink.hatch(62, 58, 3, 2, 3, 3, grey)
    ink.hatch(30, 33, 3, 2, -3, 3, shadow)
    for stroke in ("M29 58 L3 54 L15 57 Z", "M25 60 L7 66 L14 62 Z",
                   "M62 57 L87 52 L79 55 Z", "M66 60 L85 63 L75 60 Z"):
        ink.path(stroke, line, None)
    for spark in ("M12 83 L16 73 L17 80 L15 86 Z", "M70 94 L73 88 L76 90 L73 97 Z"):
        ink.path(spark, fur, line, 1.4)
    return paper(ink.finish())


def caption_font(size, bold=False):
    for face in (("georgiab.ttf", "DejaVuSerif-Bold.ttf") if bold else
                 ("georgia.ttf", "DejaVuSerif.ttf")):
        try:
            return ImageFont.truetype(face, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def make_preview(fragment, spirit, out):
    panel = Image.new("RGBA", (720, 370), "#191824")
    draw = ImageDraw.Draw(panel)
    title, subtitle = caption_font(26, True), caption_font(19)
    cards = (
        (186, fragment, "Soul Fragment", "Fragmento de Alma", "#3e3048"),
        (534, spirit, "Catcoon Spirit", "Espírito do Catcoon", "#28383f"),
    )
    for cx, sprite, en, pt, tone in cards:
        draw.rounded_rectangle((cx-166, 12, cx+166, 357), radius=14, fill=tone,
                               outline="#a78a62", width=2)
        zoom = 3 if sprite.width == 64 else 2
        preview = sprite.resize((sprite.width * zoom, sprite.height * zoom), Image.Resampling.LANCZOS)
        panel.alpha_composite(preview, (cx - preview.width // 2, 135 - preview.height // 2))
        for sign in (-1, 1):
            draw.line((cx + sign*14, 251, cx + sign*101, 251), fill="#ac9068")
        draw.polygon([(cx, 244), (cx+5, 251), (cx, 258), (cx-5, 251)], fill="#eccb8d")
        draw.text((cx, 286), en, anchor="mm", font=title, fill="#ffe8b5")
        draw.text((cx, 324), pt, anchor="mm", font=subtitle, fill="#f2e9dc")
    panel.save(out)


def main():
    root = Path(__file__).resolve().parents[1]
    mod = root / "yuna_nekomimi"
    art = root / "tools" / "sprites_catcoon"
    art.mkdir(exist_ok=True)
    fragment, spirit = draw_fragment(), draw_spirit()
    fragment.save(art / "fragmento_da_alma.png")
    spirit.save(art / "espirito_do_catcoon.png")
    make_preview(fragment, spirit, art / "sprites.png")
    with TemporaryDirectory(prefix="yuna-catcoon-soul-") as scratch:
        folder = Path(scratch)
        fragment.save(folder / f"{FRAGMENT}.png")
        spirit.save(folder / "spirit.png")
        compile_png_to_tex_xml(str(folder / f"{FRAGMENT}.png"),
                               str(mod / "images" / "inventoryimages" / f"{FRAGMENT}.tex"))
        scml = Element("spriter_data")
        for idx, (name, png, size, pivot) in enumerate((
            ("fragment", FRAGMENT, 64, .5), ("spirit", "spirit", 112, .5)
        )):
            node = SubElement(scml, "folder", id=str(idx), name=name)
            SubElement(node, "file", id="0", name=f"{png}.png", width=str(size), height=str(size),
                       pivot_x=".5", pivot_y=str(pivot))
        path = folder / f"{BANK}.scml"
        ElementTree(scml).write(path, encoding="utf-8")
        anims = [
            {"name": "fragment_idle", "bank": BANK, "facing": 255, "fps": 30, "frames": [
                {"bbox": (0, -22, 70, 72), "events": [],
                 "elements": [make_element("fragment", 0, 0, -22)]}
            ]},
            {"name": "spirit_float", "bank": BANK, "facing": 255, "fps": 30, "frames": [
                {"bbox": (0, dy, 120, 126), "events": [],
                 "elements": [make_element("spirit", 0, 0, dy, angle_deg=tilt)]}
                for i in range(40)
                for dy, tilt in [(-5 * math.sin(math.tau * i / 40), 3 * math.sin(math.tau * i / 40))]
            ]},
            {"name": "spirit_rest", "bank": BANK, "facing": 255, "fps": 30, "frames": [
                {"bbox": (0, dy, 120, 126), "events": [],
                 "elements": [make_element("spirit", 0, 0, dy)]}
                for i in range(120)
                for dy in [-3 * math.sin(math.tau * i / 120)]
            ]},
        ]
        compile_scml_build_dir(str(path), str(folder), BANK, str(mod / "anim" / f"{BANK}.zip"),
                               extra_anims=anims)


if __name__ == "__main__":
    main()
