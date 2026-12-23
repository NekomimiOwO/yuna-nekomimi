"""Draw Yuna's stamina bolt and compile it as a DST HUD texture."""

from pathlib import Path

from dst_compiler import compile_png_to_tex_xml
from yuna_ink import Ink, paper


ROOT = Path(__file__).resolve().parents[1]
ICON = "yuna_stamina_icon"


def draw_bolt():
    ink = Ink(64, 64)
    outline = "#281a15"

    # An irregular ink contour and warm paper colours match Yuna's cutouts.
    ink.path(
        "M34 11 L49 9 L39 26 L50 25 L23 55 L29 35 L16 37 L24 22 Z",
        "#f4be58", outline, 4.0,
    )
    ink.path("M49 9 L39 26 L34 27 L40 13 Z", "#b1752e", None)
    ink.path("M50 25 L23 55 L33 35 L37 30 Z", "#bd7835", None)
    ink.path("M33 13 L41 12 L31 27 L23 31 L28 21 Z", "#ffebad", None)
    ink.path("M34 31 L42 29 L35 37 L35 33 L30 41 Z", "#fff0b4", None)
    ink.path("M22 33 L28 26 M30 41 L27 47", stroke="#814e2a", width=1.1)
    return paper(ink.finish())


def main():
    icon = draw_bolt()
    output = ROOT / "tools" / f"{ICON}.png"
    icon.save(output)
    compile_png_to_tex_xml(str(output), str(ROOT / "yuna_nekomimi" / "images" / f"{ICON}.tex"))


if __name__ == "__main__":
    main()
