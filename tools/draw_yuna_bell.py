"""Draw and compile the original inventory and ground sprites for Yuna's bell."""

from pathlib import Path
from tempfile import TemporaryDirectory

import re
from PIL import Image, ImageDraw, ImageFilter

from dst_compiler import build_ktex_bytes, compile_png_to_tex_xml, compile_scml_build_dir, make_element
from yuna_ink import Ink, paper

NAME = "yuna_spirit_bell"
ICON_SIZE = 64
ICON_DRAWING_SIZE = 60
GROUND_SCALE = 1.04
INK = "#100d0e"
OUTLINE_RADIUS = 2.7


def draw_bell(charged: bool) -> Image.Image:
    scale = 3
    canvas = Image.new("RGBA", (128 * scale, 128 * scale))
    draw = ImageDraw.Draw(canvas)

    def shape(points, fill=None, outline=None, width=1):
        # Interpret the drawing's move, line, cubic and close commands.
        tokens = iter(re.findall(r"[MLCZ]|-?\d+(?:\.\d+)?", points))
        paths = []
        for cmd in tokens:
            if cmd == "M":
                path = [(float(next(tokens)), float(next(tokens)))]
                paths.append(path)
            elif cmd == "L":
                path.append((float(next(tokens)), float(next(tokens))))
            elif cmd == "C":
                p0 = path[-1]
                p1, p2, p3 = [(float(next(tokens)), float(next(tokens))) for _ in range(3)]
                for step in range(1, 17):
                    t = step / 16
                    r = 1 - t
                    path.append(tuple(
                        r**3 * a + 3*r*r*t*b + 3*r*t*t*c + t**3*d
                        for a, b, c, d in zip(p0, p1, p2, p3)
                    ))
            elif cmd == "Z":
                path.append(path[0])
        for path in paths:
            pixels = [(round(x * scale), round(y * scale)) for x, y in path]
            if fill:
                draw.polygon(pixels, fill=fill)
            if outline:
                draw.line(pixels, fill=outline, width=round(width * scale), joint="curve")

    teal = "#9eefd6" if charged else "#7b9a91"
    ribbon = "#39766b" if charged else "#3a5955"
    inner = "#326956" if charged else "#444544"

    # Curled ribbon and bronze loop.
    shape("M 58 28 C 61 20 74 17 84 12 C 92 7 99 10 98 16 C 96 24 77 29 66 34 Z", ribbon, INK, 3)
    shape("M 58 32 C 64 24 79 22 91 14", None, teal, 1.7)
    shape("M 54 24 C 54 10 73 9 75 21 C 76 29 70 34 63 34 C 57 34 54 30 54 24 Z",
          "#aa6a39", INK, 3)
    shape("M 60 23 C 60 18 68 17 69 22 C 70 26 67 29 63 29 C 61 28 60 27 60 23 Z", INK)
    shape("M 58 21 C 58 17 62 15 66 15", None, "#f5bc70", 2.1)

    # Flared shell with two points that suggest cat ears.
    shape("M 15 88 C 15 83 24 78 27 69 C 32 56 32 47 39 39 L 37 24 "
          "C 36 21 39 20 42 22 L 55 33 C 61 30 71 31 77 34 L 89 27 "
          "C 93 24 94 27 93 31 L 89 46 C 96 55 93 68 102 81 C 108 86 113 88 111 96 "
          "C 111 105 88 110 64 111 C 42 112 17 105 15 96 Z", "#c38a47", INK, 3.6)
    shape("M 88 45 C 92 56 91 67 102 81 L 108 90 L 87 96 "
          "C 78 80 82 63 76 50 C 73 44 72 39 69 35 C 77 35 85 39 88 45 Z", "#8f513b")
    shape("M 23 83 C 36 70 32 49 47 40 C 50 37 55 36 60 36 "
          "C 48 45 44 58 44 69 L 38 87 Z", "#e2a958")
    shape("M 41 30 L 44 38 L 49 36 Z", "#efb965")
    shape("M 83 38 L 89 33 L 86 42 Z", "#d59552")
    shape("M 32 74 C 40 62 39 47 49 44 M 29 79 L 27 82", None, "#f5c77b", 2)
    shape("M 94 75 L 97 79 M 96 71 L 99 75 M 49 83 L 47 86 M 53 80 L 51 85", None, "#754633", 1.2)

    # Enamel crescent and tiny rivets.
    shape("M 63 48 C 52 50 47 60 52 69 C 57 79 70 81 78 73 "
          "C 70 75 63 72 60 65 C 57 60 58 53 63 48 Z", inner, INK, 1.5)
    shape("M 61 53 C 53 55 51 64 57 70 C 62 75 68 76 74 73 "
          "C 67 73 61 69 59 64 C 57 60 58 56 61 53 Z", teal)
    shape("M 72 51 L 75 56 L 74 61 L 70 57 Z", teal, inner, 1.1)
    shape("M 42 69 L 44 66 L 47 68 L 45 71 Z M 83 64 L 84 61 L 87 64 L 86 67 Z", "#efb965")

    # Dark bell mouth, worn rim and exposed clapper.
    shape("M 15 91 C 18 84 41 82 63 83 C 87 82 106 86 111 92 C 114 101 89 111 65 111 "
          "C 39 112 15 103 15 96 Z", "#e1a45a", INK, 3)
    shape("M 23 96 C 29 91 47 90 63 90 C 81 89 98 91 104 95 C 101 102 80 107 66 107 "
          "C 45 108 26 102 23 96 Z", "#5d3940", INK, 2)
    shape("M 23 92 C 40 85 64 86 78 87 M 83 87 L 90 88", None, "#f9ce86", 1.8)
    shape("M 61 96 C 61 92 65 92 68 94 L 69 103 C 77 108 75 118 67 120 "
          "C 60 122 55 117 57 110 C 58 106 61 105 61 101 Z", "#bf833d", INK, 2.8)
    shape("M 60 111 C 62 108 66 108 69 110", None, "#f5bf74", 1.8)

    radius = round(OUTLINE_RADIUS * scale)
    silhouette = canvas.getchannel("A").filter(ImageFilter.MaxFilter(2 * radius + 1))
    outlined = Image.new("RGBA", canvas.size, INK)
    outlined.putalpha(silhouette)
    outlined.alpha_composite(canvas)
    draw = ImageDraw.Draw(outlined)
    if charged:
        shape("M 10 39 L 13 34 L 14 27 L 17 34 L 22 37 L 17 40 L 15 46 L 13 41 Z", teal)
        shape("M 102 21 L 108 17 L 110 11 L 113 17 L 118 20 L 112 23 L 111 29 L 108 24 Z", teal)

    return outlined.resize((128, 128), Image.Resampling.LANCZOS)


def draw_slot():
    """A dark inlay with a quiet crest that stays legible behind the bell."""
    art = Ink(68, 68)
    art.path("M8 2 L60 2 L66 8 L66 60 L60 66 L8 66 L2 60 L2 8 Z",
             "#493a31", "#17181c", 3.4)
    art.path("M9 6 L59 6 L62 10 L62 58 L58 62 L10 62 L6 58 L6 10 Z",
             "#263539", "#967454", 2.2)
    art.path("M13 11 L54 11 L57 14 L57 54 L54 57 L14 57 L11 54 L11 14 Z",
             "#30494b", "#172729", 1.6)
    art.path("M14 54 L55 54 L55 34 C42 47 33 41 14 48 Z", "#263d42", None)
    art.path("M40 19 C25 19 19 27 20 37 C21 46 32 51 44 44 "
             "C32 45 26 37 28 30 C29 25 33 21 40 19 Z", "#507675", None)
    art.path("M44 23 Q45 29 49 30 Q46 31 44 36 Q43 32 39 30 Q43 29 44 23 Z",
             "#638580", None)
    for x in (8, 60):
        for y in (8, 60):
            art.oval((x-2, y-2, x+2, y+2), "#b99265", "#281f21", 1)
    art.path("M12 6 L23 6 M46 6 L56 6 M7 12 L7 21", None, "#c19a6b", 1.1)
    art.path("M15 59 L20 61 M52 59 L47 61", None, "#846751", 1.1)
    return paper(art.finish())


def build_slot(mod, preview):
    path = mod / "images" / "yuna_bell_slot.tex"
    draw_slot().save(preview)
    compile_png_to_tex_xml(str(preview), str(path))


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    mod = root / "yuna_nekomimi"
    build_slot(mod, root / "tools" / "yuna_bell_slot.png")
    inventory = mod / "images" / "inventoryimages"
    inventory.mkdir(parents=True, exist_ok=True)
    states = [draw_bell(False), draw_bell(True)]
    icons = Image.new("RGBA", (2 * ICON_SIZE, ICON_SIZE))
    margin = (ICON_SIZE - ICON_DRAWING_SIZE) // 2
    for index, sprite in enumerate(states):
        icon = sprite.resize((ICON_DRAWING_SIZE, ICON_DRAWING_SIZE), Image.Resampling.LANCZOS)
        # Leave a little more space below the drawing for the durability label.
        icons.paste(icon, (index * ICON_SIZE + margin, 0))
    tex, *_ = build_ktex_bytes(icons)
    (inventory / f"{NAME}.tex").write_bytes(tex)
    entries = []
    for index, name in enumerate((NAME, f"{NAME}_charged")):
        u1 = (ICON_SIZE * index + .5) / icons.width
        u2 = (ICON_SIZE * (index + 1) - .5) / icons.width
        v1, v2 = .5 / icons.height, 1 - .5 / icons.height
        entries.append(f'<Element name="{name}.tex" u1="{u1}" u2="{u2}" v1="{v1}" v2="{v2}" />')
    (inventory / f"{NAME}.xml").write_text(
        f'<Atlas><Texture filename="{NAME}.tex" /><Elements>{"".join(entries)}</Elements></Atlas>\n',
        encoding="utf-8",
    )
    states[1].resize((320, 320), Image.Resampling.LANCZOS).save(root / "tools" / f"{NAME}.png")

    # Ground sprites use the same original artwork, scaled for DST item physics.
    with TemporaryDirectory(prefix="yuna-bell-") as scratch:
        folder = Path(scratch)
        (folder / "bell").mkdir()
        for index, sprite in enumerate(states):
            sprite.save(folder / "bell" / f"bell-{index}.png")
        scml = folder / f"{NAME}.scml"
        scml.write_text(
            '<spriter_data><folder id="0" name="bell">'
            '<file id="0" name="bell/bell-0.png" width="128" height="128" pivot_x="0.5" pivot_y="0.0625"/>'
            '<file id="1" name="bell/bell-1.png" width="128" height="128" pivot_x="0.5" pivot_y="0.0625"/>'
            '</folder></spriter_data>',
            encoding="utf-8",
        )
        bounds = (0, -56 * GROUND_SCALE, 128 * GROUND_SCALE, 128 * GROUND_SCALE)
        anims = [
            {
                "name": name, "facing": 255, "bank": NAME, "fps": 30,
                "frames": [
                    {"bbox": bounds, "events": [],
                     "elements": [make_element("bell", index, 0, 0, sx=GROUND_SCALE, sy=GROUND_SCALE)]},
                ],
            }
            for index, name in enumerate(("idle", "charged"))
        ]
        compile_scml_build_dir(str(scml), str(folder), NAME, str(mod / "anim" / f"{NAME}.zip"), extra_anims=anims)


if __name__ == "__main__":
    main()
