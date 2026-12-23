"""Add editable, layered views of Yuna to the Spriter project."""

import math
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

import yuna_head
from dst_compiler import render_anim_frame_preview


FRAME_MS = 500
PROFILE_FACES = (4, 5, 6, 7, 40, 41)
FRONT_FACES = tuple(i for i in range(33) if i not in PROFILE_FACES)
VIEWS = (("Frente", FRONT_FACES), ("Perfil", PROFILE_FACES), ("Costas", ()))
HIDDEN = {
    "hair_hat", "hairfront", "hairpigtails", "headbase_hat", "arm_upper_skin",
}


def _neutral_views(build, symbol_names):
    """Split the three mannequins on the template stage at their neck pivots."""
    timelines = {node.get("id"): node for node in build.findall("timeline")}
    refs = build.findall("mainline/key/object_ref")
    layers = []
    neck_x = {}
    for ref in sorted(refs, key=lambda node: int(node.get("z_index"))):
        timeline = timelines[ref.get("timeline")]
        obj = timeline.find("key/object")
        symbol = symbol_names[obj.get("folder")]
        frame = int(obj.get("file"))
        # The template displays the arm holding an item alongside the relaxed arm.
        if symbol in HIDDEN or (symbol in ("arm_upper", "arm_lower") and frame == 1):
            continue
        if symbol == "hand" and frame in (1, 4):
            continue
        if symbol == "headbase":
            if frame in neck_x:  # Two identical back-of-head layers in BUILD_PLAYER.
                continue
            neck_x[frame] = float(obj.get("x"))
        layers.append((timeline.get("name"), symbol, obj.attrib))

    views = [[] for _ in VIEWS]
    for name, symbol, attrs in layers:
        x = float(attrs["x"])
        view = min(neck_x, key=lambda i: abs(x - neck_x[i]))
        centered = dict(attrs, x=str(round(x - neck_x[view], 6)))
        views[view].append((name, symbol, centered))
    return views


def _matrix(attrs):
    """Spriter's rotation and scale in image coordinates (Y down)."""
    angle = math.radians(-float(attrs.get("angle", "0")))
    sx = float(attrs.get("scale_x", "1"))
    sy = float(attrs.get("scale_y", "1"))
    c, s = math.cos(angle), math.sin(angle)
    return np.array([[c * sx, -s * sy], [s * sx, c * sy]])


def _studio_layers(layers, view, hood, folders):
    """Exchange the baked game head for the individual illustrated parts."""
    for name, symbol, attrs in layers:
        if symbol == "headbase":
            parts = yuna_head.head_order(view, hood)
            if view == 2:
                parts.remove("yuna_skin")
                parts.remove("yuna_blush")
            if not hood:
                parts.remove("yuna_cowl")
            frame = str(view + (3 if hood else 0))
            for part in parts:
                px, py = yuna_head.joint(part, view)
                dx, dy = _matrix(attrs) @ (np.array([px, py]) - yuna_head.NECK)
                x = float(attrs["x"]) + dx
                y = float(attrs["y"]) - dy
                yield part, dict(attrs, folder=folders[part], file=frame, x=str(x), y=str(y))
        elif symbol == "face":
            yield "face", attrs
        elif hood and symbol == "hair":
            yield name, dict(attrs, folder=folders["yuna_hood_hair"])
        elif hood and symbol == "torso":
            yield name, dict(attrs, folder=folders["yuna_hood_torso"])
        else:
            yield name, attrs


def _add_clip(entity, title, layers, expressions, face_offsets):
    count = len(expressions) or 1
    clip = ET.SubElement(entity, "animation", id=str(len(entity.findall("animation"))),
                         name=title, length=str(count * FRAME_MS), looping="true")
    mainline = ET.SubElement(clip, "mainline")
    beats = [ET.SubElement(mainline, "key", id=str(i), time=str(i * FRAME_MS))
             for i in range(count)]

    for depth, (name, attrs) in enumerate(layers):
        layer_id = str(depth)
        timeline = ET.SubElement(clip, "timeline", id=layer_id, name=name)
        for i, beat in enumerate(beats):
            key_id = str(i) if name == "face" else "0"
            ET.SubElement(beat, "object_ref", id=layer_id, timeline=layer_id,
                          key=key_id, z_index=layer_id)
            if i and name != "face":
                continue  # Body and head layers stay on a single editable key.
            key = ET.SubElement(timeline, "key", id=key_id, time=beat.get("time"),
                                spin="0", curve_type="instant")
            obj = ET.SubElement(key, "object", attrs)
            if name == "face":
                frame = expressions[i]
                dx, dy = face_offsets.get(frame, (0, 0))
                obj.set("file", str(frame))
                obj.set("x", str(round(float(attrs["x"]) + dx, 6)))
                # Image Y grows downwards, Spriter Y grows upwards.
                obj.set("y", str(round(float(attrs["y"]) - dy, 6)))


def add_studio(root, face_offsets=None):
    """Add an editor entity. face_offsets are extra (right, down) pixels per face."""
    folders = {node.get("name"): node.get("id") for node in root.findall("folder")}
    names = {value: key for key, value in folders.items()}
    build = root.find("entity/animation[@name='BUILD_PLAYER']")
    views = _neutral_views(build, names)
    template = root.find("entity")
    template.set("id", "1")
    entity = ET.Element("entity", id="0", name="Yuna")
    root.insert(list(root).index(template), entity)
    for hood in (False, True):
        for view, (name, expressions) in enumerate(VIEWS):
            title = name + (" com capuz" if hood else "")
            layers = _studio_layers(views[view], view, hood, folders)
            _add_clip(entity, title, layers, expressions, face_offsets or {})


HEAD_LAYERS = ("yuna_ear_left", "yuna_ear_right", "yuna_skin", "yuna_blush",
               "yuna_bob", "yuna_fringe", "yuna_cowl", "yuna_ribbon")


def bake_heads(root, export):
    """Bake the editor's static head layers. DST can drop hairfront during a sprint.

    Use the actual Spriter layers so changes to their PNGs, pivots, positions,
    rotations and scales are picked up when rebuilding just the atlas.
    """
    folders = {folder.get("id"): folder for folder in root.findall("folder")}
    by_name = {f.get("name"): f for f in folders.values()}
    editor = root.find("entity[@name='Yuna']")
    build = root.find("entity/animation[@name='BUILD_PLAYER']")
    anchors = {}
    for obj in build.findall("timeline/key/object"):
        if folders[obj.get("folder")].get("name") == "headbase":
            anchors[int(obj.get("file"))] = float(obj.get("y")), np.linalg.inv(_matrix(obj.attrib))

    def write(symbol, frame, sprite):
        node = by_name[symbol].find(f"file[@id='{frame}']")
        sprite.save(export / node.get("name"))

    for hood in (False, True):
        for view, (name, _) in enumerate(VIEWS):
            title = name + (" com capuz" if hood else "")
            clip = editor.find(f"animation[@name='{title}']")
            tracks = {tl.get("id"): tl for tl in clip.findall("timeline")}
            symbols, elements = {}, []
            for ref in clip.findall("mainline/key[@id='0']/object_ref"):
                tl = tracks[ref.get("timeline")]
                obj = tl.find(f"key[@id='{ref.get('key')}']/object")
                folder = folders[obj.get("folder")]
                symbol = folder.get("name")
                if symbol not in HEAD_LAYERS:
                    continue
                file = folder.find(f"file[@id='{obj.get('file')}']")
                with Image.open(export / file.get("name")) as source:
                    sprite = source.convert("RGBA")
                px = float(obj.get("pivot_x", file.get("pivot_x")))
                py = float(obj.get("pivot_y", file.get("pivot_y")))
                symbols[symbol] = [dict(image=sprite, w=sprite.width, h=sprite.height,
                                        framenum=0, x=(0.5-px)*sprite.width, y=(py-0.5)*sprite.height)]
                # Cancel the entire mannequin transform (the back is tilted and mirrored).
                anchor_y, inverse = anchors[view]
                linear = inverse @ _matrix(obj.attrib)
                offsets = inverse @ (float(obj.get("x", "0")), anchor_y - float(obj.get("y", "0")))
                matrix = (*linear[:, 0], *linear[:, 1], *offsets)
                elements.append(dict(symbol=symbol, frame=0, matrix=matrix, z=-int(ref.get("z_index"))))
            if "yuna_fringe" not in symbols:
                raise ValueError(f"Fringe missing in {title}")
            image = render_anim_frame_preview({"elements": elements}, symbols, yuna_head.SIZE, yuna_head.NECK)
            for frame in ((0, 3) if view == 0 else (view,)):
                write("yuna_hood_headbase" if hood else "headbase", frame, image)
                if not hood:
                    # The near ear now overlaps hair below the hat cut line.
                    if view == 1:
                        under_hat = [e for e in elements if e["symbol"] != "yuna_ear_left"]
                        hat = render_anim_frame_preview({"elements": under_hat}, symbols, yuna_head.SIZE, yuna_head.NECK)
                    else:
                        hat = image.copy()
                    hat.paste((0, 0, 0, 0), (0, 0, image.width, 60))
                    write("headbase_hat", frame, hat)
