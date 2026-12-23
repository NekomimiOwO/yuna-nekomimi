"""Compile Yuna's player build and preview her feral animations."""

import struct
from pathlib import Path
import os
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile

from PIL import Image

import dst_compiler as dc
from spriter_studio import HEAD_LAYERS, bake_heads

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "yuna_nekomimi"
EXPORT = MOD / "exported" / "yuna"
PREVIEW = ROOT / "tools"


def read_run_poses(archive, bank_name="wilson"):
    """Read the player's native motion locally for previews, outside the mod package."""
    with zipfile.ZipFile(archive) as package:
        data = package.read("anim.bin")
    offset = 0

    def unpack(fmt):
        nonlocal offset
        values = struct.unpack_from("<" + fmt, data, offset)
        offset += struct.calcsize("<" + fmt)
        return values

    def string():
        nonlocal offset
        size, = unpack("I")
        offset += size
        return data[offset - size:offset].decode("ascii")

    magic, version, _, _, _, count = unpack("4sIIIII")
    if magic != b"ANIM" or version != 4:
        raise ValueError("Unexpected player animation format")
    clips = {}
    for _ in range(count):
        name = string()
        facing, bank, fps, length = unpack("BIfI")
        frames = []
        for _ in range(length):
            _, _, _, _, events = unpack("ffffI")
            offset += events * 4
            total, = unpack("I")
            frames.append([unpack("III7f") for _ in range(total)])
        if bank == dc.klei_hash(bank_name):
            clips[name, facing] = (frames, fps)

    names = {}
    total, = unpack("I")
    for _ in range(total):
        key, = unpack("I")
        names[key] = string()
    poses = {}
    for (clip, facing), (frames, fps) in clips.items():
        poses[clip, facing] = []
        for parts in frames:
            elements = []
            for symbol, idx, layer, a, b, c, d, x, y, z in parts:
                key = names[symbol]
                if names[layer] == "ARM_carry" or key in ("headbase_hat", "hair_hat", "arm_upper_skin"):
                    continue
                if key == "hand" and clip == "run_monkey_loop":
                    key = "yuna_run_hand"
                elements.append({"symbol": key, "frame": idx, "layer": names[layer],
                                 "matrix": (a, b, c, d, x, y), "z": z})
            poses[clip, facing].append({"elements": elements, "fps": fps})
    return poses


def render_previews(symbols, archive):
    """Render the packaged animations at a common scale and ground line."""
    poses = read_run_poses(archive)
    width, height = 400, 380
    background = "#ead5b2"

    def tile(action, view, index, hood=False):
        facings = (192, 5, 48) if action == "run" else (8, 5, 2)
        pose = poses["yuna_feral_" + action, facings[view]][index]
        pose = {"elements": [
            dict(e, symbol="yuna_hood_" + e["symbol"].removeprefix("yuna_"))
            if hood and e["symbol"] in ("headbase", "torso", "hair", "yuna_feral_torso") else e
            for e in pose["elements"] if e["layer"] != "yuna_feral_shirt"
        ]}
        return dc.render_anim_frame_preview(pose, symbols, (width, height), (212, 330))

    sheet = Image.new("RGBA", (4 * width, 2 * height), background)
    for column, (view, hood) in enumerate(((0, False), (1, False), (1, True), (2, False))):
        sheet.alpha_composite(tile("rise", view, -1, hood), (width * column, 0))
        sheet.alpha_composite(tile("run", view, (4, 2, 6, 10)[column], hood), (width * column, height))
    sheet.save(PREVIEW / "yuna_poses_preview.png")

    # A shared palette keeps the paper and ink colors stable between frames.
    palette = sheet.convert("RGB").quantize(128)
    frames = []
    for action, repeats in (("run", 3), ("land", 1), ("idle", 1), ("rise", 1)):
        sequence = []
        for index in range(len(poses["yuna_feral_" + action, 5])):
            sample = Image.new("RGBA", (width * 3, height), background)
            for column in range(3):
                sample.alpha_composite(tile(action, column, index), (width * column, 0))
            scaled = sample.resize((960, 304), Image.Resampling.LANCZOS).convert("RGB")
            sequence.append(scaled.quantize(palette=palette, dither=Image.Dither.NONE))
        frames.extend(sequence * repeats)
    ticks = [round(i * 100 / 30) for i in range(len(frames) + 1)]
    durations = [10 * (end-start) for start, end in zip(ticks, ticks[1:])]
    durations[-1] += 600
    frames[0].save(PREVIEW / "yuna_feral.gif", save_all=True, append_images=frames[1:],
                   loop=0, duration=durations, disposal=1)


def compile_with_klei(tool_dir, destination, export=EXPORT, base_anim_bin=None):
    """Build in isolation so a failed tool invocation preserves the last package."""
    symbols, _ = dc.read_scml_frames(export / (export.name + ".scml"), export)
    with tempfile.TemporaryDirectory(prefix="yuna-") as work:
        source = Path(work) / "exported" / (export.name + ".zip")
        source.parent.mkdir()
        build = ET.Element("Build", name=export.name)
        with zipfile.ZipFile(source, "w") as inputs:
            for name, frames in symbols.items():
                if name in HEAD_LAYERS:
                    continue
                symbol = ET.SubElement(build, "Symbol", name=name)
                for frame in frames:
                    number = str(frame["framenum"])
                    image = name + "-" + number
                    inputs.write(export / name / (image + ".png"), image + ".png")
                    bounds = {key: str(frame[key]) for key in ("x", "y", "w", "h")}
                    ET.SubElement(symbol, "Frame", bounds, framenum=number, duration="1", image=image)
            inputs.writestr("build.xml", ET.tostring(build))

        subprocess.run([tool_dir / "buildtools/windows/Python27/python.exe", "-B",
                        tool_dir / "tools/scripts/buildanimation.py", source, "--force"],
                       cwd=work, check=True)
        compiled = Path(work) / "data/anim" / source.name
        if base_anim_bin is not None:
            with zipfile.ZipFile(compiled, "a", compression=zipfile.ZIP_DEFLATED) as package:
                if "anim.bin" not in package.namelist():
                    package.writestr("anim.bin", base_anim_bin)
        with zipfile.ZipFile(compiled) as result:
            if result.testzip() is not None or not {"build.bin", "atlas-0.tex"} <= set(result.namelist()):
                raise ValueError("Incomplete Klei animation package")
        destination.parent.mkdir(parents=True, exist_ok=True)
        temporary = destination.with_suffix(".zip.tmp")
        shutil.copyfile(compiled, temporary)
        temporary.replace(destination)
    return symbols


def compile_yuna():
    import yuna_hood
    import yuna_claw
    import yuna_feral
    import yuna_feral_outfit
    rig = ET.parse(EXPORT / 'yuna.scml').getroot()
    bake_heads(rig, EXPORT)
    yuna_hood.make_frames(EXPORT)
    hood_clips = yuna_hood.motions()
    yuna_claw.make_frames(EXPORT)
    claw_clips = yuna_claw.motions()
    yuna_feral_outfit.make_frames(EXPORT)
    character_anim = dc.serialize_anim_bin(hood_clips + claw_clips + yuna_feral.motions())
    destination = MOD / "anim" / "yuna.zip"
    common = Path(os.environ.get("ProgramFiles(x86)", "")) / "Steam/steamapps/common"
    tools = common / "Don't Starve Mod Tools/mod_tools"
    if (tools / "tools/scripts/buildanimation.py").is_file():
        symbols = compile_with_klei(tools, destination, base_anim_bin=character_anim)
    else:
        symbols, _ = dc.compile_scml_build_dir(EXPORT / "yuna.scml", EXPORT, "yuna", destination, base_anim_bin=character_anim)
    yuna_hood.render_preview(symbols, hood_clips, PREVIEW / "yuna_hood.gif")
    yuna_claw.render_preview(symbols, claw_clips, PREVIEW / "yuna_claws.gif")
    render_previews(symbols, destination)
    print("Compiled Yuna including hood gestures, claw swipes and feral movement")


if __name__ == "__main__":
    compile_yuna()

