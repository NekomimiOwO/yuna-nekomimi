"""Build Yuna's original, layered cutouts from code on the player rig."""
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

from spriter_studio import HEAD_LAYERS, add_studio, bake_heads
from yuna_expressions import FACE_OFFSETS, expression
from yuna_head import SIZE, NECK, head_parts, joint, DEEP, HAIR
from yuna_ink import Ink, paper
from yuna_limbs import limb
from yuna_outfit import bare_arm, sleeve, sleeve_cuff, torso, tail

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE_DIR = ROOT.parent / "dummy_template"
TEMPLATE_EXPORT = TEMPLATE_DIR / "exported" / "esctemplate"
MOD_DIR = ROOT / "yuna_nekomimi"
EXPORTED_YUNA = MOD_DIR / "exported" / "yuna"
INK = (65, 39, 30, 255)


def parse_scml_pivots(scml_path: str) -> dict[str, dict[int, tuple[float, float]]]:
    """Reads exact per-frame pixel pivots `(px, py)` from SCML."""
    tree = ET.parse(scml_path)
    root = tree.getroot()
    pivots = {}
    for folder in root.findall("folder"):
        sname = folder.attrib["name"]
        pivots[sname] = {}
        for fn in folder.findall("file"):
            fid = int(fn.attrib["id"])
            w = float(fn.attrib["width"])
            h = float(fn.attrib["height"])
            px = float(fn.attrib.get("pivot_x", 0.5)) * w
            py = (1.0 - float(fn.attrib.get("pivot_y", 0.5))) * h
            pivots[sname][fid] = (px, py)
    return pivots


def fill_holes_2d(mask: np.ndarray) -> np.ndarray:
    """Fills interior holes of a 2D boolean mask via exact vectorized exterior flood propagation."""
    h, w = mask.shape
    padded = np.zeros((h + 2, w + 2), dtype=bool)
    padded[1:-1, 1:-1] = mask
    inv = ~padded
    ext = np.zeros_like(padded)
    ext[0, :] = inv[0, :]
    ext[-1, :] = inv[-1, :]
    ext[:, 0] = inv[:, 0]
    ext[:, -1] = inv[:, -1]
    while True:
        nxt = (
            ext
            | (np.roll(ext, 1, axis=0) & inv)
            | (np.roll(ext, -1, axis=0) & inv)
            | (np.roll(ext, 1, axis=1) & inv)
            | (np.roll(ext, -1, axis=1) & inv)
        )
        if np.array_equal(nxt, ext):
            break
        ext = nxt
    return ~ext[1:-1, 1:-1]


def fit_sprite(sprite, size):
    return sprite.resize(size, Image.Resampling.LANCZOS)


def calibrate_dst_gamma(im: Image.Image, gamma: float = 1.13, gain: float = 0.74) -> Image.Image:
    """Calibrate sprite luminance to match vanilla DST characters under daylight lighting."""
    arr = np.array(im.convert("RGBA"), dtype=np.float32)
    arr[:, :, :3] = np.clip(((arr[:, :, :3] / 255.0) ** gamma) * gain * 255.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8))


def write_frame(node, sprite, px, py, calibrate: bool = True):
    """Spriter stores pivot Y relative to the bottom edge."""
    if calibrate:
        sprite = calibrate_dst_gamma(sprite)
    path = Path(EXPORTED_YUNA) / node.get("name")
    path.parent.mkdir(exist_ok=True, parents=True)
    sprite.save(path)
    node.attrib.update(width=str(sprite.width), height=str(sprite.height),
                       pivot_x=f"{px / sprite.width:.7f}", pivot_y=f"{1 - py / sprite.height:.7f}")


def add_folder(root, name, count):
    index = len(root.findall("folder"))
    folder = ET.Element("folder", id=str(index), name=name)
    root.insert(index, folder)
    for frame in range(count):
        ET.SubElement(folder, "file", id=str(frame), name=f"{name}/{name}-{frame}.png")
    return folder


def add_clothing_arms(root):
    cuff = add_folder(root, "arm_lower_cuff", 1)
    write_frame(cuff[0], *sleeve_cuff())
    for symbol in ("arm_lower", "arm_upper", "arm_upper_skin"):
        folder = add_folder(root, f"yuna_bare_{symbol}", 0)
        source = "arm_upper" if symbol == "arm_upper_skin" else symbol
        for node in root.find(f"folder[@name='{source}']").findall("file"):
            index = int(node.get("id"))
            if symbol == "arm_upper_skin" and index > 2:
                continue
            name = folder.get("name")
            frame = ET.SubElement(folder, "file", id=str(index), name=f"{name}/{name}-{index}.png")
            size = int(node.get("width")), int(node.get("height"))
            pivot = float(node.get("pivot_x")) * size[0], (1 - float(node.get("pivot_y"))) * size[1]
            write_frame(frame, bare_arm(source, index, size, pivot), *pivot)


def add_run_frames(root):
    """Match the wrist and ankle pivots expected by the player's six-facing run."""
    hand = root.find("folder[@name='hand']")
    foot = root.find("folder[@name='foot']")
    run_hand = add_folder(root, "yuna_run_hand", 0)

    def variant(folder, frame, source, width, height, dx=0, dy=0):
        name = folder.get("name")
        node = ET.SubElement(folder, "file", id=str(frame), name=f"{name}/{name}-{frame}.png")
        px = float(source.get("pivot_x")) * width - dx
        py = (1 - float(source.get("pivot_y"))) * height - dy
        if name == "foot":
            write_frame(node, limb(name, frame, (width, height), (px, py)), px, py)
        else:
            with Image.open(EXPORTED_YUNA / source.get("name")) as sprite:
                write_frame(node, fit_sprite(sprite, (width, height)), px, py, calibrate=False)

    # The older character template stops at hand 19 and foot 7. The recovery
    # animation still references the extended hand slots after the run ends.
    variant(hand, 22, hand[0], 110, 105, -2, -5)
    variant(hand, 23, hand[3], 105, 100)
    # These poses rotate and stretch the soles. Offset each ankle in the
    # foot's local axes so the kicking frames stay joined to the leg.
    variant(foot, 8, foot[0], 58, 80, -2, -19)
    variant(foot, 9, foot[1], 54, 86, -2, -9)
    variant(foot, 10, foot[2], 59, 90, -6, -24)
    variant(foot, 11, foot[3], 82, 100, 20, -8)

    # The front and back views enlarge their fists during the stride.
    # Resize those two run sprites around the wrist. The side view keeps
    # its own proportions, and regular fists are still used outside the run.
    variant(run_hand, 4, hand[4], 54, 51, 3, -6)
    variant(run_hand, 5, hand[5], 54, 54, 0, 1)
    variant(run_hand, 22, hand.find("file[@id='22']"), 110, 105)
    variant(run_hand, 23, hand.find("file[@id='23']"), 105, 100)


def nape(view, hood):
    """Loose ends behind the jaw. The native rear view draws hair in front."""
    art = Ink(148, 144)
    if view == 2 or hood:
        return art.finish()
    art.path("M18 49 Q6 101 34 128 L33 114 L59 130 L53 109 L96 104 L91 128 L115 113 L114 129 Q150 85 115 45 Z",
             DEEP, width=3.2)
    art.path("M21 67 Q19 108 48 119 L39 99 L36 107 Z", HAIR, None)
    return paper(art.finish())


def icon_head():
    """Neutral face assembled from precisely the same paths, at UI brightness."""
    image = Image.new("RGBA", SIZE)
    for layer in head_parts(0, False).values():
        image.alpha_composite(layer)
    face, px, py = expression(0)
    image.alpha_composite(face, (round(NECK[0]+5.45-px), round(NECK[1]-63.2-py)))
    return image.crop(image.getbbox())


def build_all_yuna_sprites():
    template = TEMPLATE_EXPORT / "esctemplate.scml"
    tree = ET.parse(template)
    root = tree.getroot()
    pivots = parse_scml_pivots(template)
    face_folder = root.find("folder[@name='face']")
    for idx in sorted(FACE_OFFSETS):
        if face_folder.find(f"file[@id='{idx}']") is None:
            ET.SubElement(face_folder, "file", id=str(idx), name=f"face/face-{idx}.png")
    for name, count in (("yuna_hood_headbase", 4), ("yuna_hood_hair", 4),
                        ("yuna_hood_pigtails", 5), ("yuna_hood_torso", 11)):
        add_folder(root, name, count)
    for name in HEAD_LAYERS:
        add_folder(root, name, 6)
    layers = [head_parts(view, hood) for hood in (False, True) for view in range(3)]
    empty = Image.new("RGBA", (2, 2))
    for folder in root.findall("folder"):
        symbol = folder.get("name")
        for node in folder.findall("file"):
            idx = int(node.get("id"))
            if symbol in HEAD_LAYERS:
                write_frame(node, layers[idx][symbol], *joint(symbol, idx % 3))
            elif symbol in ("headbase", "headbase_hat", "yuna_hood_headbase"):
                # Final composite is baked from the editor layers after registration.
                node.attrib.update(width=str(SIZE[0]), height=str(SIZE[1]),
                                   pivot_x=str(NECK[0]/SIZE[0]), pivot_y=str(1-NECK[1]/SIZE[1]))
                (EXPORTED_YUNA / symbol).mkdir(exist_ok=True, parents=True)
            elif symbol in ("hair", "hair_hat", "yuna_hood_hair"):
                write_frame(node, nape(idx, symbol == "yuna_hood_hair"), 74, 28)
            elif symbol == "face":
                write_frame(node, *expression(idx))
            elif symbol == "face_sail":
                write_frame(node, *expression(0))
            elif symbol in ("torso", "yuna_hood_torso"):
                view = 1 if idx in (3, 4, 5) else 2 if idx in (6, 7, 8) else 0
                sprite = torso(view, symbol == "yuna_hood_torso")
                write_frame(node, sprite, sprite.width / 2, 86)
            elif symbol in ("hand", "leg", "foot", "arm_upper", "arm_lower"):
                size = int(node.get("width")), int(node.get("height"))
                pivot = pivots[symbol][idx]
                draw = sleeve if symbol.startswith("arm_") else limb
                write_frame(node, draw(symbol, idx, size, pivot), *pivot)
            elif symbol == "tail" and idx in (0, 6):
                write_frame(node, tail(), 170, 170)
            elif symbol == "SWAP_ICON":
                icon = icon_head()
                canvas = Image.new("RGBA", (268, 244))
                canvas.alpha_composite(icon, ((268-icon.width)//2, (244-icon.height)//2))
                write_frame(node, canvas, 134, 122, calibrate=False)
            else:
                write_frame(node, empty, 1, 1)

    add_clothing_arms(root)
    add_run_frames(root)
    add_studio(root, FACE_OFFSETS)
    bake_heads(root, EXPORTED_YUNA)
    ET.indent(tree, space="    ")
    tree.write(EXPORTED_YUNA / "yuna.scml", encoding="utf-8", xml_declaration=True)
    print("Built Yuna's player sprites and editable expressions")


if __name__ == "__main__":
    build_all_yuna_sprites()
