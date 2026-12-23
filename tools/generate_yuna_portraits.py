"""
Generates all hand-inked Klei-style Portraits, Select Screen Busts, Avatars, Map Icons,
Mod Icon, SWAP_ICON, and Parchment/Gold 'YUNA' Name Banners for the Yuna (Nekomimi) DST mod.
"""

import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import dst_compiler as dc
from build_quad_anims import compile_yuna
from preview_expressions import ANIM_DIR, load_poses, render_pose
import generate_yuna_sprites as gs

from yuna_ink import Ink, paper

MOD_DIR = gs.MOD_DIR


def portrait():
    """Use Yuna's standing idle pose for the character selection art."""
    export = gs.EXPORTED_YUNA
    symbols, frames = dc.read_scml_frames(export / "yuna.scml", export)
    for frame in frames:
        image = frame["image"]
        frame["empty"] = image.getbbox() is None
        if not frame["empty"]:
            # Undo the world sprite color calibration for the unlit menu.
            rgba = np.array(image)
            rgb = rgba[:, :, :3] / (255 * 0.74)
            rgba[:, :, :3] = np.rint(np.clip(rgb, 0, 1) ** (1 / 1.13) * 255).astype(np.uint8)
            frame["image"] = Image.fromarray(rgba)
    idle = load_poses(ANIM_DIR, ["front"], animated=False)[0][0]
    scene = render_pose(idle, symbols, hood=False)
    figure = scene.crop(scene.getbbox())
    scale = min(366/figure.width, 514/figure.height)
    figure = figure.resize((round(figure.width*scale), round(figure.height*scale)), Image.Resampling.LANCZOS)
    framed = Image.new("RGBA", (491, 654))
    framed.alpha_composite(figure, ((491-figure.width)//2, 564-figure.height))
    return framed


def generate_yuna_name_banner(gold: bool = False) -> Image.Image:
    """
    Draws 'YUNA' in authentic Don't Starve Together pointed gothic-serif parchment lettering
    (876x434) with subtle paper grain, soft inner bevel, and smooth Gaussian drop shadow.
    """
    w, h = 876, 434
    ss = 2
    mw, mh = w * ss, h * ss

    def spts(seq):
        return [(x * ss, y * ss) for x, y in seq]

    letters = [
        # 'Y' with playful cat-ear horn tips
        [
            (72, 74), (138, 66), (168, 180), (202, 68), (264, 74),
            (248, 94), (190, 232), (194, 344), (212, 362), (130, 364),
            (150, 344), (148, 232), (88, 94),
        ],
        # 'U'
        [
            (278, 96), (344, 90), (330, 112), (334, 290), (366, 318),
            (402, 288), (400, 112), (386, 92), (452, 96), (438, 116),
            (440, 306), (400, 364), (332, 364), (292, 306), (292, 116),
        ],
        # 'N'
        [
            (474, 92), (534, 88), (604, 256), (602, 108), (588, 90),
            (652, 88), (638, 108), (642, 360), (594, 364), (520, 192),
            (522, 340), (536, 358), (474, 362), (488, 340), (488, 112),
        ],
        # 'A' with pointed apex
        [
            (736, 62), (776, 72), (836, 344), (854, 362), (782, 364),
            (794, 344), (780, 282), (710, 286), (696, 344), (710, 362),
            (646, 362), (666, 342), (720, 72),
        ],
    ]
    a_hole = [(742, 144), (718, 246), (768, 244)]

    # 1. Clean 2x supersampled letter silhouette mask (A counter cutout strictly punched out)
    mask_ss = Image.new("L", (mw, mh), 0)
    mdraw = ImageDraw.Draw(mask_ss)
    for poly in letters:
        mdraw.polygon(spts(poly), fill=255)
    mdraw.polygon(spts(a_hole), fill=0)

    # 2. Smooth dark drop shadow behind letters
    shadow_mask = mask_ss.resize((w, h), Image.Resampling.LANCZOS)
    shadow = Image.new("RGBA", (w, h), (18, 14, 12, 0))
    shadow_paste = Image.new("RGBA", (w, h), (18, 14, 12, 210))
    shadow_shifted = Image.new("L", (w, h), 0)
    shadow_shifted.paste(shadow_mask, (8, 11))
    shadow_shifted = shadow_shifted.filter(ImageFilter.GaussianBlur(radius=6.5))
    shadow.paste(shadow_paste, (0, 0), shadow_shifted)

    # 3. Outline ink & warm Klei parchment gradient + inner top bevel highlight
    eroded_ss = mask_ss.filter(ImageFilter.MinFilter(size=11))
    outer_arr = np.array(mask_ss) > 127
    inner_arr = np.array(eroded_ss) > 127
    border_arr = outer_arr & (~inner_arr)

    ys = np.linspace(0.0, 1.0, mh, dtype=np.float32)[:, None]
    if gold:
        top_rgb = np.array([244.0, 214.0, 150.0], dtype=np.float32)
        bot_rgb = np.array([186.0, 144.0, 72.0], dtype=np.float32)
    else:
        top_rgb = np.array([124.0, 122.0, 126.0], dtype=np.float32)
        bot_rgb = np.array([82.0, 80.0, 84.0], dtype=np.float32)

    grad = top_rgb * (1.0 - ys[:, :, None]) + bot_rgb * ys[:, :, None]
    grad = np.broadcast_to(grad, (mh, mw, 3)).copy()

    # Subtle top-left bevel glint along inner top rim
    shifted_down = np.roll(inner_arr, shift=8, axis=0)
    bevel_arr = inner_arr & (~shifted_down)
    grad[bevel_arr] = np.clip(grad[bevel_arr] * 1.14 + 10.0, 0, 255)

    fg_ss = np.zeros((mh, mw, 4), dtype=np.uint8)
    fg_ss[inner_arr, :3] = np.clip(grad[inner_arr], 0, 255).astype(np.uint8)
    fg_ss[inner_arr, 3] = 255
    fg_ss[border_arr] = gs.INK

    fg = Image.fromarray(fg_ss).resize((w, h), Image.Resampling.LANCZOS)
    fg = paper(fg)

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(shadow)
    out.alpha_composite(fg)
    return out


def generate_ghost_head_avatar() -> Image.Image:
    """Fit the same two Spriter cutouts to the 64px ghost slot."""
    rig = os.path.join(MOD_DIR, "exported", "ghost_yuna_build")
    comp = Image.open(os.path.join(rig, "ghost_tail", "ghost_tail-0.png")).convert("RGBA")
    face = Image.open(os.path.join(rig, "ghost_eyes", "ghost_eyes-0.png")).convert("RGBA")
    comp.alpha_composite(face, (30,69))
    bbox = comp.getbbox()
    if bbox:
        comp = comp.crop(bbox)
    w, h = comp.size
    scale = min(58.0 / w, 58.0 / h)
    nw, nh = max(1, int(round(w * scale))), max(1, int(round(h * scale)))
    resized = comp.resize((nw, nh), Image.Resampling.LANCZOS)
    av = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    av.alpha_composite(resized, ((64 - nw) // 2, (64 - nh) // 2))
    return av


def portrait_frame():
    """A scratched dusk vignette with a brass bell and a split black-ink rim."""
    pen = Ink(491, 654)
    ink, bark, brass = "#18121b", "#49313a", "#d5a361"
    rim = ("M246 76 L335 96 L396 151 L423 208 L451 323 L434 468 "
           "L373 566 L309 608 L244 625 L158 605 L83 542 L48 458 "
           "L40 310 L65 202 L118 139 L165 99 Z")
    pen.path(rim, bark, ink, 14)
    pen.path(rim, None, brass, 2)
    inset = ("M246 91 L326 108 L382 157 L411 216 L435 322 L422 461 "
             "L362 556 L303 594 L244 609 L162 590 L96 534 L61 452 "
             "L55 315 L78 211 L129 149 L170 114 Z")
    pen.path(inset, "#67606a", ink, 7)
    # Stagger the tree line behind the figure, leaving both ears clear.
    pen.oval((161, 120, 313, 272), "#958477")
    pen.oval((184, 116, 318, 261), "#67606a")
    for x, y, height in [(91,412,139), (119,419,93), (149,431,178),
                         (347,422,151), (378,417,112), (399,415,172)]:
        top = y - height
        pen.path(f"M{x} {top} L{x+10} {top+52} L{x+5} {top+47} "
                 f"L{x+19} {y} L{x-18} {y} L{x-7} {top+44} L{x-12} {top+52} Z",
                 "#504755", "#403844", 2)
    pen.path("M65 400 Q130 421 219 398 Q323 383 423 409 L416 458 "
             "L358 550 L302 589 L244 604 L166 585 L101 529 L68 449 Z",
             "#928276", None)
    for x, y in [(84, 424), (114, 523), (311, 564), (365, 478), (227, 580)]:
        pen.hatch(x, y, 6, dx=7, dy=-4, color="#5c4b49")
    for x, y, r in [(141,199,7), (351,178,5), (109,263,4), (372,229,8), (292,134,4)]:
        pen.path(f"M{x} {y-2*r} L{x+r/3} {y-2} L{x+r} {y} L{x+2} {y+2} "
                 f"L{x} {y+2*r} L{x-2} {y+2} L{x-r} {y} L{x-2} {y-2} Z",
                 "#ffe4b2", None)
    for sign in (-1, 1):
        def crest(points, fill):
            coords = [(246 + sign*x, y) for x, y in points]
            pen.path("M" + " L".join(f"{x} {y}" for x, y in coords) + " Z", fill, ink, 5)
        crest([(0,101),(49,66),(102,69),(74,84),(127,91),(78,105),(40,96)], bark)
        crest([(0,604),(54,596),(89,572),(70,607),(33,626),(15,616)], bark)
        crest([(3,81),(46,50),(42,84),(17,105)], brass)
    pen.oval((232,46,259,74), brass, ink, 6)
    pen.path("M215 103 Q223 63 246 64 Q271 62 279 103 L285 112 "
             "Q249 125 208 112 Z", brass, ink, 6)
    pen.path("M221 102 Q244 111 273 102", None, ink, 3)
    pen.oval((238,110,254,126), brass, ink, 4)
    pen.path("M228 622 L246 601 L262 622 L246 640 Z", brass, ink, 6)
    return paper(pen.finish())


def icon_frame():
    frame = Ink(128, 128)
    frame.path("M3 4 L124 3 L126 123 L3 125 Z", "#1f1519", None)
    frame.path("M8 9 L120 8 L119 119 L9 120 Z", "#56392e", "#cc9352", 3)
    frame.path("M14 15 L114 14 L113 113 L14 114 Z", "#caa579", "#241921", 4)
    for x in (9, 119):
        for y in (9, 119):
            frame.oval((x-3, y-3, x+3, y+3), "#e5bf77", "#2a1820", 1)
    return paper(frame.finish())


def generate_selection_art():
    yuna_raw = portrait()

    # 1. bigportraits/yuna.png & bigportraits/yuna_none.png (491x654 inside the portrait frame)
    bg_frame = portrait_frame()
    # The opening narrows sharply near the upper corners. Leave both ears
    # below the crest and keep the card layout separate from the bust crop.
    figure = yuna_raw.crop(yuna_raw.getbbox())
    figure.thumbnail((274, 378), Image.Resampling.LANCZOS)
    left = (bg_frame.width - figure.width) // 2 + 4
    floor = 566
    shadow = Image.new("RGBA", bg_frame.size)
    ImageDraw.Draw(shadow).ellipse((182, floor - 10, 289, floor + 8), fill=(24, 21, 20, 120))
    big_im = bg_frame.copy()
    big_im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(radius=4)))
    big_im.alpha_composite(figure, (left, floor - figure.height))

    bp_dir = os.path.join(MOD_DIR, "bigportraits")
    os.makedirs(bp_dir, exist_ok=True)
    yuna_bp_png = os.path.join(bp_dir, "yuna.png")
    yuna_none_bp_png = os.path.join(bp_dir, "yuna_none.png")
    big_im.save(yuna_bp_png)
    big_im.save(yuna_none_bp_png)

    dc.compile_png_to_tex_xml(yuna_bp_png, element_name="yuna.tex")
    dc.compile_png_to_tex_xml(yuna_none_bp_png, element_name="yuna_none_oval.tex")

    with open(os.path.join(bp_dir, "yuna_none.xml"), "r", encoding="utf-8") as f:
        xml_txt = f.read()
    el_oval = xml_txt.split("<Elements>")[1].split("</Elements>")[0]
    el_std = el_oval.replace('name="yuna_none_oval.tex"', 'name="yuna_none.tex"')
    xml_both = f'<Atlas><Texture filename="yuna_none.tex" /><Elements>{el_oval}{el_std}</Elements></Atlas>\n'
    with open(os.path.join(bp_dir, "yuna_none.xml"), "w", encoding="utf-8") as f:
        f.write(xml_both)

    # 2. selectscreen_portraits/yuna.png & yuna_silho.png (188x284 bust with soft elliptical bottom fade)
    sel_dir = os.path.join(MOD_DIR, "images", "selectscreen_portraits")
    os.makedirs(sel_dir, exist_ok=True)
    bust_crop = yuna_raw.crop((45, 40, 432, 427))
    bw, bh = bust_crop.size
    b_scale = min(175.0 / bw, 198.0 / bh)
    bnw, bnh = int(round(bw * b_scale)), int(round(bh * b_scale))
    bust_resized = bust_crop.resize((bnw, bnh), Image.Resampling.LANCZOS)

    sel_im = Image.new("RGBA", (188, 284), (0, 0, 0, 0))
    px0, py0 = (188 - bnw) // 2, 258 - bnh
    sel_im.alpha_composite(bust_resized, (px0, py0))

    # Smooth circular/elliptical bottom fade matching Klei selectscreen portraits (`y=194..258`)
    sel_arr = np.array(sel_im).astype(np.float32)
    sy, sx = np.mgrid[0:284, 0:188]
    ell_r = np.sqrt(((sx - 94.0) / 80.0) ** 2 + (np.maximum(0.0, sy - 194.0) / 62.0) ** 2)
    fade = np.where(sy > 194, np.clip((1.0 - ell_r) / 0.50, 0.0, 1.0), 1.0)
    sel_arr[:, :, 3] *= fade
    sel_im = Image.fromarray(np.clip(sel_arr, 0, 255).astype(np.uint8))

    sel_png = os.path.join(sel_dir, "yuna.png")
    sel_im.save(sel_png)
    dc.compile_png_to_tex_xml(sel_png, element_name="yuna.tex")

    sil_arr = np.array(sel_im)
    sil_mask = sil_arr[:, :, 3] > 40
    sil_arr[sil_mask] = [0, 0, 0, 255]
    sil_png = os.path.join(sel_dir, "yuna_silho.png")
    Image.fromarray(sil_arr).save(sil_png)
    dc.compile_png_to_tex_xml(sil_png, element_name="yuna_silho.tex")


def generate_mod_icon(head):
    frame = icon_frame()
    head = head.crop(head.getbbox())
    head.thumbnail((96, 96), Image.Resampling.LANCZOS)
    frame.alpha_composite(head, ((frame.width - head.width) // 2, (frame.height - head.height) // 2))
    path = os.path.join(MOD_DIR, "modicon.png")
    frame.save(path)
    dc.compile_png_to_tex_xml(path, element_name="modicon.tex")


def generate_all_portraits_and_icons():
    generate_selection_art()
    # Tight crisp head+ears crop reused across HUD avatars, saveslot, minimap, modicon, and SWAP_ICON
    head_tight = gs.icon_head()

    def fit_centered(src: Image.Image, box_w: int, box_h: int, max_w: float, max_h: float) -> Image.Image:
        sc = min(max_w / src.width, max_h / src.height)
        rw, rh = max(1, int(round(src.width * sc))), max(1, int(round(src.height * sc)))
        r_im = src.resize((rw, rh), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (box_w, box_h), (0, 0, 0, 0))
        canvas.alpha_composite(r_im, ((box_w - rw) // 2, (box_h - rh) // 2))
        return canvas

    # 3. saveslot_portraits/yuna.png (120x104)
    save_dir = os.path.join(MOD_DIR, "images", "saveslot_portraits")
    os.makedirs(save_dir, exist_ok=True)
    save_im = fit_centered(head_tight, 120, 104, 104.0, 96.0)
    save_png = os.path.join(save_dir, "yuna.png")
    save_im.save(save_png)
    dc.compile_png_to_tex_xml(save_png, element_name="yuna.tex")

    # 4. avatars/avatar_yuna.png, self_inspect_yuna.png, avatar_ghost_yuna.png (64x64)
    av_dir = os.path.join(MOD_DIR, "images", "avatars")
    os.makedirs(av_dir, exist_ok=True)
    av_im = fit_centered(head_tight, 64, 64, 58.0, 58.0)
    av_png = os.path.join(av_dir, "avatar_yuna.png")
    av_im.save(av_png)
    dc.compile_png_to_tex_xml(av_png, element_name="avatar_yuna.tex")

    si_png = os.path.join(av_dir, "self_inspect_yuna.png")
    av_im.save(si_png)
    dc.compile_png_to_tex_xml(si_png, element_name="self_inspect_yuna.tex")

    gav_png = os.path.join(av_dir, "avatar_ghost_yuna.png")
    generate_ghost_head_avatar().save(gav_png)
    dc.compile_png_to_tex_xml(gav_png, element_name="avatar_ghost_yuna.tex")

    # 5. map_icons/yuna.png (64x64 with maroon DST minimap outline around Yuna's head)
    map_dir = os.path.join(MOD_DIR, "images", "map_icons")
    os.makedirs(map_dir, exist_ok=True)
    map_im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    av_head_map = fit_centered(head_tight, 64, 64, 54.0, 54.0)
    alpha = Image.fromarray(np.array(av_head_map)[:, :, 3]).filter(ImageFilter.MaxFilter(5))
    border = Image.new("RGBA", (64, 64), (156, 38, 38, 255))
    border.putalpha(alpha)
    map_im.alpha_composite(border)
    map_im.alpha_composite(av_head_map)
    map_png = os.path.join(map_dir, "yuna.png")
    map_im.save(map_png)
    dc.compile_png_to_tex_xml(map_png, element_name="yuna.tex")

    generate_mod_icon(head_tight)

    # 7. names_yuna.png & names_gold_yuna.png (876x434, Element name="yuna.tex")
    names_png = os.path.join(MOD_DIR, "images", "names_yuna.png")
    names_gold_png = os.path.join(MOD_DIR, "images", "names_gold_yuna.png")
    generate_yuna_name_banner(gold=False).save(names_png)
    generate_yuna_name_banner(gold=True).save(names_gold_png)
    dc.compile_png_to_tex_xml(names_png, element_name="yuna.tex")
    dc.compile_png_to_tex_xml(names_gold_png, element_name="yuna.tex")


if __name__ == "__main__":
    generate_all_portraits_and_icons()
    compile_yuna()

