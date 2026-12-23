"""Compile Yuna's original collar art and hollow stump recipe icon."""

from pathlib import Path
from PIL import Image
from tempfile import TemporaryDirectory

from dst_compiler import compile_png_to_tex_xml, compile_scml_build_dir, make_element
from yuna_ink import Ink, paper

NAME = "yuna_catcoon_collar"
OUTLINE = "#261916"


def draw_collar():
    ink = Ink(64, 64)
    ink.path("M7 30 Q8 15 29 12 Q45 8 56 20 Q63 30 49 42 "
             "Q32 52 16 44 Q7 41 7 30 Z M15 30 Q15 39 28 39 "
             "Q42 39 52 25 Q46 15 30 19 Q19 21 15 30 Z",
             "#9f3e35", OUTLINE, 2.4)
    ink.path("M10 32 Q14 44 29 43 Q44 42 54 30", None, "#e37358", 2)
    strokes(ink, "M20 16 Q29 14 38 14 M48 36 L50 33", "#e0896a", 1.4)
    ink.oval((29, 39, 39, 49), "#d59f4b", OUTLINE, 2)
    ink.oval((24, 45, 42, 60), "#e6b451", OUTLINE, 2.2)
    ink.path("M29 57 Q33 49 39 55", None, "#674321", 2.2)
    ink.path("M28 53 Q29 49 34 48", None, "#ffe7a1", 1.5)
    return paper(ink.finish())


def strokes(ink, paths, color, width):
    for path in paths.split("M")[1:]:
        ink.path("M" + path, None, color, width)


def moving_kit():
    # The stump is empty until the resident settles.
    ink = Ink(64, 64)
    edge, dark, bark, light = "#211416", "#58342a", "#98603d", "#d79759"
    ink.path("M13 16 L9 10 L18 12 L21 6 Q34 10 43 6 L46 11 L53 9 L50 20 "
             "L54 26 L51 25 L53 40 L61 50 L52 49 L55 56 L40 52 L17 53 L8 58 "
             "L11 48 L3 50 L11 38 L13 26 L8 28 Z", bark, edge, 2.6)
    ink.path("M13 17 L20 20 L16 39 L10 45 L14 33 L14 23 Z "
             "M44 17 L49 15 L47 34 L51 44 L47 41 L52 51 L39 48 Z", dark, None)
    ink.path("M12 13 L18 14 L22 7 Q32 11 43 7 L46 12 L52 10 L48 17 "
             "Q34 24 14 18 Z", "#eab971", edge, 1.8)
    ink.path("M20 15 L24 11 Q31 14 42 10 L44 14 Q36 19 20 15 Z", dark, edge, 1.4)
    strokes(ink, "M28 18 L31 21 L29 23 L31 26 M16 17 L19 20 M41 17 L40 20", edge, 1.3)
    ink.path("M17 48 Q19 42 18 36 Q19 22 32 22 C44 20 45 38 43 47 L48 52 L15 53 Z",
             light, edge, 1.9)
    ink.path("M20 50 Q21 43 21 36 Q23 26 31 26 C43 25 39 39 42 50 Z", "#251619", edge, 2)
    ink.path("M22 49 L24 41 L27 46 L31 43 L30 47 L38 44 L37 47 L42 50 Z", "#67402e", None)
    strokes(ink, "M7 48 L14 40 L17 26 M13 50 L17 43 M47 31 L48 40 L54 46 M51 41 L58 48", light, 1.4)
    strokes(ink, "M7 48 L11 47 L16 41 M14 54 L17 48 M46 42 L49 47 L48 48 L51 52 "
             "M15 22 L14 30 M50 22 L49 33 M24 21 L21 25", edge, 1.4)
    ink.path("M14 51 Q28 47 43 49 L49 54 Q39 57 30 55 L24 58 L16 55 L11 56 Z",
             "#cb924a", edge, 1.9)
    strokes(ink, "M15 53 L23 50 M22 55 L30 51 M33 53 L43 51 M37 54 L43 55", "#ffe096", 1.6)
    strokes(ink, "M18 52 L21 54 M29 53 L33 51 M41 53 L46 54", dark, 1.3)
    ink.path("M10 43 Q4 44 4 37 Q10 37 10 43 Z M51 51 Q54 44 61 43 Q60 51 51 51 Z",
             "#9cac53", edge, 1.6)
    return paper(ink.finish())


def main():
    mod = Path(__file__).resolve().parents[1] / "yuna_nekomimi"
    sprite, kit = draw_collar(), moving_kit()
    out = Path(__file__).resolve().parent / "sprites_catcoon"
    out.mkdir(exist_ok=True)
    preview = Image.new("RGBA", (152, 80), "#e8d4b0")
    for i, art in enumerate((sprite, kit)):
        preview.alpha_composite(art, (40 + 72 * i - art.width // 2, 40 - art.height // 2))
    preview.resize((608, 320), Image.Resampling.NEAREST).save(out / "coleira.png")
    kit.save(out / "kit.png")
    with TemporaryDirectory(prefix="yuna-collar-") as scratch:
        folder = Path(scratch)
        for key, icon in ((NAME, sprite), ("yuna_catcoon_kit", kit)):
            png = folder / f"{key}.png"
            icon.save(png)
            compile_png_to_tex_xml(str(png), str(mod / "images" / "inventoryimages" / f"{key}.tex"))
        scml = folder / f"{NAME}.scml"
        scml.write_text(
            f'<spriter_data><folder id="0" name="collar"><file id="0" name="{NAME}.png" '
            'width="64" height="64" pivot_x="0.5" pivot_y="0.5"/></folder>'
            '</spriter_data>',
            encoding="utf-8",
        )
        anims = [
            {"name": "idle", "bank": NAME, "facing": 255, "fps": 30, "frames": [
                {"bbox": (0, -20, 66, 66), "events": [],
                 "elements": [make_element("collar", 0, 0, -20)]}
            ]},
        ]
        compile_scml_build_dir(str(scml), str(folder), NAME, str(mod / "anim" / f"{NAME}.zip"),
                               extra_anims=anims)


if __name__ == "__main__":
    main()
