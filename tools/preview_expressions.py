"""Render Yuna's Spriter pieces in local DST poses without rebuilding the mod.

    python tools/preview_expressions.py --output poses.png
    python tools/preview_expressions.py --hood --poses happy sad angry sleepy --output hood.png
    python tools/preview_expressions.py --faces --output faces.png
    python tools/preview_expressions.py --output run.gif
"""

import argparse
import os
from pathlib import Path

from PIL import Image

import build_quad_anims
import dst_compiler


COMMON = Path(os.environ.get("ProgramFiles(x86)", "")) / "Steam/steamapps/common"
ANIM_DIR = COMMON / "Don't Starve Together/data/anim"
SCML = build_quad_anims.EXPORT / "yuna.scml"

# Archive suffix, Wilson animation, facing mask and representative frame.
POSES = {
    "front": ("idles", "idle_loop", 8, 0),
    "side": ("idles", "idle_loop", 5, 0),
    "back": ("idles", "idle_loop", 2, 0),
    "meditate": ("emotes_sit", "emote_loop_sit2", 255, 24),
    "happy": ("emotes", "emote_happycheer", 255, 31),
    "sad": ("emotes", "emote_sad", 255, 34),
    "angry": ("emotes", "emote_angry", 255, 27),
    "sleepy": ("emotes", "emote_sleepy", 255, 35),
    "eat": ("actions_eat", "eat", 255, 39),
    "hungry": ("actions_eat", "hungry", 255, 28),
    "punch": ("attacks", "punch", 8, 8),
    "strike": ("attacks", "atk", 8, 4),
    "run": ("basic", "run_loop", 5, 3),
    "feral-front": ("yuna", "yuna_feral_run", 192, 1),
    "feral-side": ("yuna", "yuna_feral_run", 5, 0),
    "feral-back": ("yuna", "yuna_feral_run", 48, 4),
}
HOOD = {
    "headbase": "yuna_hood_headbase",
    "torso": "yuna_hood_torso",
    "yuna_feral_torso": "yuna_hood_feral_torso",
    "hair": "yuna_hood_hair",
    "hairpigtails": "yuna_hood_pigtails",
}
BACKGROUND = (244, 230, 205)


def load_poses(anim_dir, names, animated):
    archives = {}
    poses = []
    for name in names:
        suffix, clip, facing, index = POSES[name]
        if suffix not in archives:
            path = (build_quad_anims.MOD / "anim/yuna.zip" if suffix == "yuna"
                    else anim_dir / f"player_{suffix}.zip")
            archives[suffix] = build_quad_anims.read_run_poses(path)
        frames = archives[suffix][clip, facing]
        poses.append(frames if animated else [frames[index]])
    return poses


def face_studies(anim_dir, indices):
    """Preview the expression sheet at the two neutral head poses."""
    from yuna_expressions import FACE_OFFSETS, SIDE

    idle = build_quad_anims.read_run_poses(anim_dir / "player_idles.zip")
    parts = {"headbase", "hair", "hairfront", "hairpigtails", "cheeks", "face"}
    for number in indices:
        facing = 5 if number in SIDE else 8
        elements = []
        for item in idle["idle", facing][0]["elements"]:
            if item["symbol"] not in parts:
                continue
            if item["symbol"] == "face":
                a, b, c, d, x, y = item["matrix"]
                dx, dy = FACE_OFFSETS.get(number, (0, 0))
                item = dict(item, frame=number, matrix=(a, b, c, d, x + dx, y + dy))
            elements.append(item)
        yield [{"elements": elements}]


def render_pose(frame, symbols, hood):
    elements = []
    for part in frame["elements"]:
        if part.get("layer") == "yuna_feral_shirt":
            continue
        key = part["symbol"]
        if hood:
            key = HOOD.get(key, key)
        # Ignore item slots, FX and other assets outside Yuna's Spriter build.
        if key not in symbols:
            continue
        number = part["frame"]
        sprite = next((s for s in symbols[key] if s["framenum"] == number), None)
        if sprite is None:
            raise ValueError(f"Missing sprite {key}/{number} in the SCML")
        if not sprite["empty"]:
            elements.append(dict(part, symbol=key))

    # Leave room for forward lunges and raised arms. A common origin preserves
    # the ground line, apparent size and travel across all poses in the sheet.
    image = dst_compiler.render_anim_frame_preview(
        {"elements": elements}, symbols, (512, 512), (232, 400)
    )
    bounds = image.getbbox()
    if not bounds:
        raise ValueError("This pose contains no visible Yuna sprites")
    if 0 in bounds[:2] or 512 in bounds[2:]:
        raise ValueError("Pose extends beyond the preview canvas. Check the sprite pivots.")
    return image


def render_sheet(poses, symbols, columns, hood):
    rows = (len(poses) + columns - 1) // columns
    clips = [[render_pose(f, symbols, hood) for f in clip] for clip in poses]
    bounds = [image.getbbox() for clip in clips for image in clip]
    left, top, right, bottom = zip(*bounds)
    crop = (min(left) - 16, min(top) - 16, max(right) + 16, max(bottom) + 16)
    width, height = crop[2] - crop[0], crop[3] - crop[1]
    for tick in range(max(map(len, clips))):
        sheet = Image.new("RGB", (width * columns, height * rows), BACKGROUND)
        for i, clip in enumerate(clips):
            tile = clip[tick % len(clip)].crop(crop)
            position = (i % columns * width, i // columns * height)
            sheet.paste(tile, position, tile)
        yield sheet


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--output", required=True, type=Path, help="PNG contact sheet or animated GIF")
    parser.add_argument("--scml", type=Path, default=SCML)
    parser.add_argument("--anim-dir", type=Path, default=ANIM_DIR)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--poses", choices=POSES, nargs="+")
    mode.add_argument("--faces", type=int, nargs="*", help="PNG sheet of all or selected face IDs")
    parser.add_argument("--hood", action="store_true")
    parser.add_argument("--columns", type=int)
    args = parser.parse_args()
    if args.output.suffix.lower() not in (".png", ".gif"):
        parser.error("--output must end in .png or .gif")
    if args.columns is not None and args.columns < 1:
        parser.error("--columns must be positive")
    animated = args.output.suffix.lower() == ".gif"
    symbols, frames = dst_compiler.read_scml_frames(args.scml, args.scml.parent)
    for sprite in frames:
        sprite["empty"] = sprite["image"].getbbox() is None
    if args.faces is not None:
        if animated:
            parser.error("--faces requires .png output")
        indices = args.faces or sorted(s["framenum"] for s in symbols["face"])
        names = [str(i) for i in indices]
        poses = list(face_studies(args.anim_dir, indices))
        columns = args.columns or 7
    else:
        names = args.poses or (["feral-front", "feral-side", "feral-back"] if animated else list(POSES))
        poses = load_poses(args.anim_dir, names, animated)
        columns = args.columns or 4
    sheets = render_sheet(poses, symbols, min(columns, len(names)), args.hood)
    first = next(sheets)
    if animated:
        # Native player clips here run at 30 Hz. GIF timestamps use 10 ms units.
        fps = poses[0][0]["fps"]
        count = max(map(len, poses))
        times = [round(i * 100 / fps) for i in range(count + 1)]
        durations = [(end - start) * 10 for start, end in zip(times, times[1:])]
        first.save(args.output, save_all=True, append_images=list(sheets), duration=durations, loop=0)
    else:
        first.save(args.output)
    print(f"{args.output}  {first.width}x{first.height}  {', '.join(names)}")


if __name__ == "__main__":
    main()
