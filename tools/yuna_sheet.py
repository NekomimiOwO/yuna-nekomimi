"""Make Yuna's contact sheet from the active Spriter projects. Run after building."""
from pathlib import Path
import json
from xml.etree import ElementTree as ET

from PIL import Image, ImageDraw

OUTPUT = Path(__file__).resolve().parent
EXPORTED = OUTPUT.parent / "yuna_nekomimi" / "exported"
WIDTH = 2200
MARGIN = 20


def pieces():
    # The working directories also contain old experiments, so follow the SCML.
    for rig in ("yuna", "ghost_yuna_build"):
        folder = EXPORTED / rig
        for node in ET.parse(folder / (rig + ".scml")).findall("folder"):
            for frame in node.findall("file"):
                name = frame.get("name")
                with Image.open(folder / name) as source:
                    sprite = source.convert("RGBA")
                bbox = sprite.getchannel("A").getbbox()
                if bbox is None:
                    continue  # Invisible slots for the character animation bank.
                yield (node.get("name"), int(frame.get("id"))), (
                    sprite.crop(bbox), dict(file=rig + "/" + name, crop=bbox,
                    size=sprite.size, pivot=[float(frame.get("pivot_x", 0)),
                                             float(frame.get("pivot_y", 1))]))


def contact_sheet(parts):
    # Keep consecutive cels together. Allow the tiny face symbols more space
    # than the large ghost effects in the viewing copy.
    def group(*names):
        return [key for name in names for key in parts if key[0] == name]

    tails = group("tail")
    ears = [key for pair in zip(group("yuna_ear_left"), group("yuna_ear_right"))
            for key in pair]
    fx = group("ghost_FX")
    rows = [
        group("headbase") + tails[:1] + group("SWAP_ICON") + tails[1:] + group("yuna_hood_headbase"),
        group("headbase_hat", "yuna_bob"),
        group("yuna_skin", "yuna_fringe", "yuna_cowl", "yuna_ribbon"),
        group("hair") + ears + group("hair_hat", "yuna_blush"),
        group("torso", "yuna_hood_torso"),
        group("yuna_feral_torso"),
        group("yuna_hood_feral_torso"),
        group("yuna_bare_arm_upper", "yuna_bare_arm_upper_skin", "yuna_bare_arm_lower", "arm_lower_cuff", "yuna_tail_seam"),
        group("arm_upper", "arm_lower", "leg", "foot"),
        group("hand", "yuna_run_hand", "yuna_claw"),
        group("face", "face_sail"),
    ]
    placed = {}

    def row(keys, top, left=0, width=WIDTH, height=230, spacing=10):
        images = [parts[k][0] for k in keys]
        widths = sum(im.width for im in images)
        tallest = max(im.height for im in images)
        scale = min((width - spacing * len(keys)) / widths, height / tallest)
        gap = (width - scale * widths) / len(keys)
        x = left + gap / 2
        h = round(tallest * scale)
        for k, im in zip(keys, images):
            assert k not in placed, k
            y = top + (h - im.height * scale) / 2
            placed[k] = (MARGIN + x, MARGIN + y, scale)
            x += gap + scale * im.width
        return top + h

    y = 0
    for i, keys in enumerate(rows):
        y = row(keys, y, spacing=12 if i < 5 else 15) + 12
    for view in range(3):
        hood = group("yuna_hood_pull")[9*view:9*view+9]
        swipe = group("yuna_sweep")[8*view:8*view+8]
        left = row(hood, y, width=1232, height=122)
        right = row(swipe, y, left=1250, width=WIDTH-1250, height=122)
        y = max(left, right) + 8
    y = row(group("ghost_body", "ghost_tail", "ghost_eyes"), y + 8, height=176)
    y = row(fx[:19], y + 10, height=148)
    y = row(fx[19:], y + 8, height=165)
    assert placed.keys() == parts.keys(), parts.keys() - placed.keys()
    # Keep the GitHub preview lightweight. The transparent atlas is full-size.
    zoom = 1.7
    w, h = round((WIDTH + 2*MARGIN)*zoom), round((y + 2*MARGIN)*zoom)
    tile = Image.new("RGB", (32, 32), "#ffffff")
    draw = ImageDraw.Draw(tile)
    draw.rectangle((0, 0, 15, 15), "#e5e5e5")
    draw.rectangle((16, 16, 31, 31), "#e5e5e5")
    canvas = Image.new("RGB", (w, h))
    for py in range(0, h, 32):
        for px in range(0, w, 32):
            canvas.paste(tile, (px, py))
    for key, (x, y, scale) in placed.items():
        im = parts[key][0]
        cut = im.resize((round(zoom*scale*im.width), round(zoom*scale*im.height)),
                        Image.Resampling.LANCZOS)
        canvas.paste(cut, (round(x*zoom), round(y*zoom)), cut)
    return canvas, list(placed)


def atlas(parts, order):
    """Keep each original pixel, plus a map for restoring the padding and pivots."""
    width, margin = 3200, 10
    # Use a fresh set of shelves for the larger ghost transitions to keep the
    # player cutouts together. Equal heights stay in the order of the preview.
    boxes = {}
    bottom = margin
    group = None
    def by_size(key):
        return key[0].startswith("ghost_"), -parts[key][0].height

    for key in sorted(order, key=by_size):
        if group != by_size(key)[0]:
            group = by_size(key)[0]
            shelves = []
        im = parts[key][0]
        shelf = next((s for s in shelves if s[0] + im.width + margin <= width), None)
        if shelf is None:
            shelf = [margin, bottom]
            shelves.append(shelf)
            bottom += im.height + margin
        boxes[key] = (shelf[0], shelf[1], im.width, im.height)
        shelf[0] += im.width + margin
    image = Image.new("RGBA", (width, bottom))
    index = {}
    for key in order:
        sprite, data = parts[key]
        rect = boxes[key]
        image.paste(sprite, rect[:2])
        index[data["file"]] = dict(rect=rect, size=data["size"], crop=data["crop"],
                                   pivot=data["pivot"])
    return image, index


def main():
    parts = dict(pieces())
    preview, order = contact_sheet(parts)
    image, index = atlas(parts, order)
    assert len(index) == len(parts)
    preview.save(OUTPUT / "yuna_pecas.png")
    image.save(OUTPUT / "yuna_pecas_transparente.png")
    (OUTPUT / "yuna_pecas.json").write_text(json.dumps(index, indent=2), encoding="utf8")
    print(len(index), "sprites", preview.size, image.size)


if __name__ == "__main__":
    main()
