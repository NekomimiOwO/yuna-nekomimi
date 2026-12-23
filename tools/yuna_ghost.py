"""Small ink cutouts for Yuna's ghost and projection. Rebuild with python yuna_ghost.py."""
import math
import os
from pathlib import Path
import xml.etree.ElementTree as ET

from PIL import Image

from build_quad_anims import MOD, PREVIEW, compile_with_klei, read_run_poses
import dst_compiler as dc
from generate_yuna_portraits import generate_ghost_head_avatar
from yuna_ink import Ink

RIG = MOD / "exported/ghost_yuna_build"
SCML = RIG / "ghost_yuna_build.scml"
INK, IVORY, FOLD = "#19151b", "#fffbe1", "#ded7bd"
FACE_PIVOT = (109, 45)
BODY_PIVOT = (132, 536)


def strokes(a, lines, color, width):
    for line in lines.split("M")[1:]:
        a.path("M"+line, None, color, width)


def spirit_body(frame):
    """The ghost_tail symbol is the whole sheet, including its moving hem."""
    a = Ink(264, 448)
    t = math.tau * frame / 16
    wave = round(math.sin(t)*10)
    lift = round(math.cos(t)*7)
    mid = 130+wave
    # One outline for both ears and body, slightly uneven like a brush stroke.
    edge = ("M48 111 Q31 83 35 15 Q65 23 96 51 Q133 37 170 52 "
            "Q194 30 230 18 Q231 75 217 108 "
            f"C238 149 243 281 {227+wave} {336+lift} L{214+wave} {313+lift} "
            f"Q{210+wave} 351 {mid+49} {391-lift} L{mid+48} {368-lift} "
            f"L{mid+29} {405-lift} L{mid+28} {391-lift} L{mid} {428-lift} "
            f"L{mid-22} {390+lift} L{mid-21} {408+lift} "
            f"Q{mid-49} 380 {mid-57} {347+lift} L{mid-60} {369+lift} "
            f"L{mid-83} {305-lift} L{mid-89} {327-lift} "
            f"C{23+wave} 271 23 161 48 111 Z")
    a.path(edge, IVORY, INK, 7)
    # Inner ears and a few broken tapering lines; keep the belly empty.
    a.path("M53 84 L49 39 Q68 47 80 60 L60 53 Z", FOLD, None)
    strokes(a, "M53 85 Q49 62 49 39 Q68 47 79 58 M186 60 L217 39 Q217 65 209 86",
           INK, 3.2)
    a.path("M190 59 L214 44 L209 75 L207 54 Z", FOLD, None)
    a.path(f"M{mid-47} 325 L{mid-38} {368+lift} L{mid-30} 350 "
           f"Q{mid-26} 377 {mid-7} {402-lift} L{mid-24} 367 "
           f"L{mid-31} 374 Z", FOLD, None)
    strokes(a, f"M{mid+40} 332 L{mid+25} {382-lift} M{mid+30} 358 L{mid+19} {387-lift} "
           f"M{mid-55} 313 L{mid-46} 351 M{mid+69} 295 L{mid+61} 334", "#736a61", 2.2)
    return a.finish()


def face(index):
    a = Ink(208, 174)
    # Yuna's bangs completely cover the eyes. Only the mouth changes shape.
    fringe = ("M21 28 Q20 53 15 77 Q45 70 60 43 L54 81 "
              "Q79 72 93 46 L90 78 Q119 67 131 40 L128 71 "
              "Q149 65 158 48 L183 78 Q188 55 176 24")
    a.path(fringe, IVORY, INK, 5.5)
    strokes(a, "M42 29 L34 50 M51 26 L45 39 M117 20 L111 36 M162 19 L169 38", "#615651", 2.4)
    if index == 0:
        a.path("M80 100 Q84 122 104 105 Q122 121 128 99", None, INK, 7)
    elif index == 1:
        a.path("M79 102 Q91 89 104 101 Q118 90 130 103", None, INK, 6)
        strokes(a, "M84 99 L92 114 L98 98 M112 98 L118 113 L125 99", INK, 4)
    elif index == 2:
        a.path("M89 102 Q105 118 120 101", None, INK, 6)
    else:
        a.oval((91,93,117,121), INK)
        a.oval((96,109,112,118), "#dc9991")
    for x in (53,155):
        if index == 2:
            a.oval((x-19,94,x+18,112), "#e6aca3")
        for dx in (-6,5):
            a.path(f"M{x+dx+4} 96 L{x+dx-3} 108", None, "#9a6261", 3.6)
    img = a.finish()
    width = 149 if index == 3 else 185
    cut = Image.new("RGBA", img.size)
    cut.alpha_composite(img.resize((width, img.height), Image.Resampling.LANCZOS),
                        ((img.width-width)//2 - (5 if index == 3 else 0), 0))
    return cut

def transition(index, body):
    """Keep the pale silhouette through the native squash and stretch."""
    if 8 <= index <= 10:
        w, h, pivot = [(246,458,519), (213,467,504), (228,541,592)][index-8]
        return body.resize((w,h), Image.Resampling.LANCZOS), (w//2,pivot)
    if index < 8:
        a = Ink(205, 102)
        a.path("M9 51 Q31 40 67 53 C112 67 165 48 189 15 Q176 67 123 74 "
               "L137 84 Q78 88 67 71 Q46 52 9 51 Z", IVORY, INK, 5)
        a.path("M79 71 Q96 78 114 77", None, INK, 2)
        s = (1,1,.96,.88,.71,.5,.28,.12)[index]
        im = a.finish().resize((round(205*s),round(102*s)), Image.Resampling.LANCZOS)
        return im, (im.width//2+135+6*index*index, im.height//2+22+index*index*2)

    a = Ink(230, 540)
    a.path("M115 11 C212 76 246 263 188 450 L176 406 L157 493 L147 452 "
           "L117 525 L87 452 L79 486 L53 405 L47 445 C9 322 1 107 115 11 Z",
           IVORY, INK, 7)
    w,h,offset = {11:(202,516,79), 12:(179,468,-5), 13:(144,501,-19), 14:(82,358,-136),
                  15:(47,187,-45), 16:(24,98,-10), 17:(174,291,8), 18:(177,452,29)}[index]
    return a.finish().resize((w,h), Image.Resampling.LANCZOS), (w//2,h-offset)


def revival_effect(index, size):
    """Stretch a pale spirit flame, then let its wisps curl away."""
    width, height = size
    if index <= 30:
        phase = (index - 20) / 10
        sway = round(34 * math.sin(phase * math.tau))
        flame = Ink(260, 350)
        flame.path(f"M130 342 Q24 328 14 199 Q54 235 46 145 "
                   f"L29 115 Q84 125 82 53 L107 78 Q{130+sway} 49 {126+sway} 8 "
                   "Q184 57 181 119 L209 78 Q198 169 222 176 L244 148 "
                   "Q267 296 130 342 Z", IVORY, INK, 7)
        flame.path(f"M128 324 Q64 282 64 220 L100 245 Q88 185 {133+sway} 116 "
                   "Q125 203 161 215 L195 180 Q199 292 128 324 Z",
                   "#9ecbcd", None)
        flame.path("M128 310 Q93 278 126 220 Q138 257 159 256 Q150 290 128 310 Z",
                   IVORY, None)
        image = flame.finish()
    elif index <= 33:
        spark = Ink(48, 194)
        spark.path("M24 4 Q14 84 5 113 Q19 132 22 190 Q27 144 43 105 Q29 74 24 4 Z",
                   IVORY, INK, 4)
        image = spark.finish()
    else:
        wisp = Ink(220, 124)
        wisp.path("M8 98 Q104 109 166 49 L145 56 Q177 32 210 8 "
                  "Q199 90 121 97 L142 84 Q73 129 8 98 Z", IVORY, INK, 5)
        wisp.path("M69 98 Q135 89 176 55 Q155 87 69 98 Z", "#9ecbcd", None)
        image = wisp.finish()
    return image.resize((width, height), Image.Resampling.LANCZOS)


def cutouts():
    tree = ET.parse(SCML)
    root = tree.getroot()
    folders = {f.get("name"): f for f in root.findall("folder")}

    def put(name, index, im, pivot):
        entry = folders[name].find(f"file[@id='{index}']")
        im.save(RIG / entry.get("name"))
        entry.attrib.update(width=str(im.width), height=str(im.height),
                            pivot_x=f"{pivot[0]/im.width:.8f}", pivot_y=f"{1-pivot[1]/im.height:.8f}")

    for i in range(4):
        put("ghost_eyes", i, face(i), FACE_PIVOT)
    for i in range(16):
        put("ghost_tail", i, spirit_body(i), BODY_PIVOT)
    base = spirit_body(0)
    put("ghost_body", 0, base, (132, 116))  # hit uses an origin near the face
    for i in range(19):
        put("ghost_FX", i, *transition(i, base))
    # Match the offsets expected by the game's revive animation.
    for entry in folders["ghost_FX"].findall("file"):
        index = int(entry.get("id"))
        if index >= 20:
            size = int(entry.get("width")), int(entry.get("height"))
            revival_effect(index, size).save(RIG / entry.get("name"))
    for ref in root.iter("object_ref"):
        entry = folders[ref.get("name")].find("file")
        for axis in ("pivot_x", "pivot_y"):
            ref.set("abs_"+axis, entry.get(axis))
    tree.write(SCML, encoding="UTF-8", xml_declaration=True)


def studio_clip():
    # Only the editor preview lives in the zip. DST supplies its own ghost bank.
    elements = [
        {"symbol":"ghost_tail", "layer":"ghost_tail", "frame":0, "z":2,
         "matrix":(1,0,0,1,0,19.95)},
        {"symbol":"ghost_eyes", "layer":"ghost_eyes", "frame":0, "z":1,
         "matrix":(.9994,-.0308,.0308,.9994,6.75,-401.75)},
    ]
    frame = {"bbox":(0,-293,264,448), "elements":elements}
    return dc.serialize_anim_bin([{"name":"anim", "bank":"BUILD_PLAYER", "fps":10, "frames":[frame]}])


def preview(symbols, poses):
    canvas = Image.new("RGB", (892, 350), "#4d464d")
    for i,(clip, frame) in enumerate([("idle",0),("angry",16),("shy",24),("shock_loop",2)]):
        pose = poses[clip,255][frame]
        im = dc.render_anim_frame_preview(pose, symbols, (720,960), (333,820))
        im = im.crop(im.getbbox())
        im.thumbnail((195,273), Image.Resampling.LANCZOS)
        canvas.paste(im, (111+223*i-im.width//2,175-im.height//2), im)
    canvas.save(PREVIEW / "yuna_ghost_preview.png")


def main():
    dest = MOD / "anim/ghost_yuna_build.zip"
    common = Path(os.environ.get("ProgramFiles(x86)", "")) / "Steam/steamapps/common"
    tools = common / "Don't Starve Mod Tools/mod_tools"
    archive = common / "Don't Starve Together/data/anim/player_ghost_withhat.zip"
    cutouts()
    base_anim = studio_clip()
    if (tools / "tools/scripts/buildanimation.py").is_file():
        symbols = compile_with_klei(tools, dest, export=RIG, base_anim_bin=base_anim)
    else:
        symbols, _ = dc.compile_scml_build_dir(SCML, RIG, RIG.name, dest, base_anim_bin=base_anim)
    avatar = MOD / "images/avatars/avatar_ghost_yuna.png"
    generate_ghost_head_avatar().save(avatar)
    dc.compile_png_to_tex_xml(str(avatar), element_name=avatar.with_suffix(".tex").name)
    if archive.is_file():
        preview(symbols, read_run_poses(archive, bank_name="ghost"))
    print("Compiled ghost, transitions and avatar.")


if __name__ == "__main__":
    main()
