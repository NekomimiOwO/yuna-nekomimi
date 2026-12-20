"""
Generates all hand-inked Klei-style Portraits, Select Screen Busts, Avatars, Map Icons,
Mod Icon, SWAP_ICON, and Parchment/Gold 'YUNA' Name Banners for the Yuna (Nekomimi) DST mod.
"""

import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import dst_compiler as dc
from yuna_head import CREAM, SHADE
from yuna_ink import Ink, paper
from build_quad_anims import compile_yuna
from yuna_limbs import limb
from yuna_outfit import torso, tail
import generate_yuna_sprites as gs

TEMPLATE_DIR = gs.TEMPLATE_DIR
MOD_DIR = gs.MOD_DIR


def portrait():
    """Pose the new cutouts for the large selection card, in unlit UI colours."""
    scene = Image.new("RGBA", (320, 354))
    scene.alpha_composite(tail().transpose(Image.Transpose.FLIP_LEFT_RIGHT), (18, 109))
    for side in (-1, 1):
        leg = limb("leg", 0, (70, 80), (35, 20))
        foot = limb("foot", 0, (100, 100), (50, 35))
        if side == 1:
            leg = leg.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            foot = foot.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        center = 143 + side * 11
        scene.alpha_composite(leg, (center-35, 259))
        scene.alpha_composite(foot, (center-50, 279))
    scene.alpha_composite(torso(0, False).resize((118, 125), Image.Resampling.LANCZOS), (84, 177))
    head = gs.icon_head().rotate(5, Image.Resampling.BICUBIC, expand=True)
    scene.alpha_composite(head, (143 - head.width//2, 102-head.height//2))
    for side in (-1, 1):
        sleeve = Ink(92, 114)
        sleeve.path("M51 32 Q15 36 14 65 C13 90 45 98 53 78 Q72 68 68 49 L58 18 L26 28 L28 47 Z",
                    CREAM, width=3.7)
        sleeve.path("M50 83 L50 66 L40 70 L55 44 L28 45 L26 27 L57 19 L61 42 L67 55 Z", SHADE, None)
        sleeve.path("M54 36 L37 62 L42 48 Z", "#70423c", None)
        sleeve.path("M27 27 L57 17 L65 38 L29 48 Z", CREAM, width=3)
        sleeve.hatch(24, 58, 4, 4, 5, 11)
        sleeve.hatch(32, 30, 6, 5, 4, 12, "#97634c")
        arm = paper(sleeve.finish())
        hand = limb("hand", 4 if side < 0 else 0, (96, 96), (48, 48))
        hand = hand.rotate(165, Image.Resampling.BICUBIC)
        if side < 0:
            arm = arm.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            hand = hand.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        x = 143 + side*54
        y = 181 if side < 0 else 173
        scene.alpha_composite(arm, (x-46, y-24))
        scene.alpha_composite(hand, (x-48, y-48))
    figure = scene.crop(scene.getbbox())
    scale = min(366/figure.width, 514/figure.height)
    figure = figure.resize((round(figure.width*scale), round(figure.height*scale)), Image.Resampling.LANCZOS)
    framed = Image.new("RGBA", (491, 654))
    framed.alpha_composite(figure, ((491-figure.width)//2, 564-figure.height))
    return framed


def generate_yuna_name_banner(gold: bool = False) -> Image.Image:
    """
    Draws 'YUNA' in authentic Don't Starve Together pointed gothic-serif parchment lettering
    (876x434) with subtle Klei paper grain, soft inner bevel, and smooth Gaussian drop shadow.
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
    grain = Image.open(TEMPLATE_DIR / "exported/esctemplate/SWAP_ICON/Texture template.png").convert("L")
    texture = np.array(grain, dtype=np.float32)
    texture = (texture - texture.mean()) / 128.0
    height, width = texture.shape
    grain = np.tile(texture, ((h + height - 1)//height, (w + width - 1)//width))[:h, :w]
    color = np.array(fg, dtype=np.float32)
    bright = color[:, :, :3] @ np.array([0.299, 0.587, 0.114]) > 45
    factor = np.where((color[:, :, 3] > 40) & bright, 1 + grain * 0.09, 1)
    color[:, :, :3] = np.clip(color[:, :, :3] * factor[:, :, None], 0, 255)
    fg = Image.fromarray(color.astype(np.uint8))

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


def generate_selection_art():
    yuna_raw = portrait()

    # 1. bigportraits/yuna.png & bigportraits/yuna_none.png (491x654 inside Klei's oval frame!)
    bg_frame = Image.open(os.path.join(TEMPLATE_DIR, "bigportraits", "esctemplate.png")).convert("RGBA")
    bg_arr = np.array(bg_frame)
    filled = gs.fill_holes_2d(bg_arr[:, :, 3] > 80)
    inner_oval = np.array(
        Image.fromarray(np.where(filled, 255, 0).astype(np.uint8)).filter(ImageFilter.MinFilter(29))
    ) > 127
    yy = np.mgrid[0 : bg_frame.height, 0 : bg_frame.width][0]
    clip_mask_arr = (inner_oval | (yy < 240) | (np.array(yuna_raw.getchannel("A")) > 0)).astype(np.uint8) * 255
    clip_mask = Image.fromarray(clip_mask_arr).filter(ImageFilter.GaussianBlur(radius=1.5))

    # Subtle ground shadow under Yuna's feet inside the oval Constant scene + soft oval clip
    yuna_framed = Image.new("RGBA", bg_frame.size, (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(yuna_framed)
    sdraw.ellipse([166, 548, 290, 574], fill=(24, 21, 20, 120))
    yuna_framed = yuna_framed.filter(ImageFilter.GaussianBlur(radius=4.5))
    yuna_framed.alpha_composite(yuna_raw)

    clipped = Image.new("RGBA", bg_frame.size, (0, 0, 0, 0))
    clipped.paste(yuna_framed, (0, 0), clip_mask)

    big_im = bg_frame.copy()
    big_im.alpha_composite(clipped)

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

    # 6. modicon.png (128x128: template frame + crisp high-res head+ears)
    modicon_bg = Image.open(os.path.join(TEMPLATE_DIR, "modicon.png")).convert("RGBA")
    head_mod = fit_centered(head_tight, 128, 128, 108.0, 108.0)
    modicon_bg.alpha_composite(head_mod)
    modicon_png = os.path.join(MOD_DIR, "modicon.png")
    modicon_bg.save(modicon_png)
    dc.compile_png_to_tex_xml(modicon_png, element_name="modicon.tex")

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

