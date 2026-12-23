"""Draw and compile the inventory, ground and hand sprites for the Straw Ball."""

from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from dst_compiler import compile_png_to_tex_xml, compile_scml_build_dir, make_element
from yuna_ink import Ink, paper

NAME = "yuna_strawball"
OUTLINE = "#241a12"
WORLD_SCALE = 1.5
HAND_SIZE = round(42 * WORLD_SCALE)


def draw_ball():
    ink = Ink(64, 64)
    ink.path("M16 38 Q7 29 13 19 Q20 9 34 11 Q42 7 48 17 Q58 21 57 34 "
             "Q58 46 45 53 Q40 59 31 54 Q19 56 13 47 Q10 43 16 38 Z",
             "#b88a42", OUTLINE, 3.0)
    ink.path("M16 39 Q13 28 19 20 Q25 13 34 14 Q46 12 51 24 "
             "Q56 36 48 46 Q35 53 22 48 Z", "#d5ad5d", None)
    ink.path("M13 26 Q30 16 49 18 M17 21 Q29 13 42 15 "
             "M15 35 Q38 38 54 28 M18 44 Q32 50 50 40 "
             "M26 52 Q41 48 54 36", None, "#795328", 1.6)
    ink.path("M19 16 Q28 22 27 34 Q24 47 32 54 M24 14 Q38 23 35 35 "
             "Q31 46 39 53 M29 14 Q47 26 43 39 Q42 48 46 48",
             None, "#724a28", 1.7)
    ink.path("M17 30 Q30 24 42 25 M16 33 Q28 29 34 31 M21 38 Q35 43 50 33 "
             "M25 41 Q41 45 48 37 M23 46 Q34 50 42 46", None, "#f9d98b", 1.25)
    ink.path("M35 25 Q43 22 52 16 Q56 13 57 8 Q57 19 49 24 Q42 28 35 28 Z",
             "#8c8e46", OUTLINE, 1.25)
    ink.path("M34 29 Q40 29 47 33 Q52 35 59 33 Q56 40 49 38 Q41 34 34 31 Z",
             "#b3a05b", OUTLINE, 1.3)
    ink.oval((30, 24, 39, 31), "#92954c", OUTLINE, 1.4)
    return paper(ink.finish())


def main():
    mod = Path(__file__).resolve().parents[1] / "yuna_nekomimi"
    inventory = mod / "images" / "inventoryimages"
    sprite = draw_ball()
    with TemporaryDirectory(prefix="yuna-strawball-") as scratch:
        folder = Path(scratch)
        icon = folder / f"{NAME}.png"
        sprite.save(icon)
        compile_png_to_tex_xml(str(icon), str(inventory / f"{NAME}.tex"))
        sprite.save(folder / "ball.png")
        # The grip sits just behind and below the ball's centre.
        hand = sprite.resize((HAND_SIZE, HAND_SIZE), Image.Resampling.LANCZOS)
        hand.save(folder / "swap_object.png")
        scml = folder / f"{NAME}.scml"
        scml.write_text(
            '<spriter_data>'
            '<folder id="0" name="ball"><file id="0" name="ball.png" '
            'width="64" height="64" pivot_x="0.5" pivot_y="0.5"/></folder>'
            '<folder id="1" name="swap_object"><file id="0" name="swap_object.png" '
            # Native throwables use one sprite for indices 0..2. Idle and run request 1.
            f'width="{HAND_SIZE}" height="{HAND_SIZE}" klei_duration="3" '
            f'pivot_x="{0.5 - 12/HAND_SIZE}" pivot_y="{0.5 - 14/HAND_SIZE}"/></folder>'
            '</spriter_data>',
            encoding="utf-8",
        )
        anims = [
            {
                "name": name, "bank": NAME, "facing": 255, "fps": 30,
                "frames": [
                    {"bbox": (0, -22 * WORLD_SCALE, 84 * WORLD_SCALE, 84 * WORLD_SCALE), "events": [],
                     "elements": [make_element("ball", 0, 0, -22 * WORLD_SCALE, angle_deg=angle,
                                              sx=WORLD_SCALE, sy=WORLD_SCALE)]}
                    for angle in angles
                ],
            }
            for name, angles in (("idle", (0,)), ("spin", range(0, 360, 30)))
        ]
        compile_scml_build_dir(str(scml), str(folder), NAME, str(mod / "anim" / f"{NAME}.zip"),
                               extra_anims=anims)


if __name__ == "__main__":
    main()
