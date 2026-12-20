"""Compile Yuna's player build and preview her native six-facing sprint."""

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
    poses = read_run_poses(archive)
    template = ROOT.parent / "dummy_template" / "anim" / "esctemplate.zip"
    standing = dc.extract_template_reference_poses(template)
    hooded = dc.extract_template_reference_poses(template, hood_up=True)
    background = (242, 226, 202, 255)
    width, height = 452, 424

    def tile(pose, hood=False):
        if hood:
            pose = {"elements": [
                dict(element, symbol="yuna_hood_" + element["symbol"])
                if element["symbol"] in ("headbase", "torso", "hair") else element
                for element in pose["elements"]
            ]}
        return dc.render_anim_frame_preview(pose, symbols, (width, height), (195, 335))

    # The game uses mirrors for the opposite three directions. All views
    # share one pixel scale and ground line, including the standing poses.
    views = [(192, "down", False), (5, "side", False), (5, "side", True), (48, "up", False)]
    sheet = Image.new("RGBA", (4 * width, 2 * height), background)
    for column, (facing, view, hood) in enumerate(views):
        sheet.alpha_composite(tile((hooded if hood else standing)[view]), (width * column, 0))
        frame = poses["run_monkey_loop", facing][(1, 0, 3, 4)[column]]
        sheet.alpha_composite(tile(frame, hood), (width * column, height))
    sheet.save(PREVIEW / "yuna_poses_preview.png")

    frames = []
    durations = []
    for index, pose in enumerate(poses["run_monkey_loop", 5]):
        sample = Image.new("RGBA", (width * 3, height), background)
        for column, facing in enumerate((192, 5, 48)):
            sample.alpha_composite(tile(poses["run_monkey_loop", facing][index]), (width * column, 0))
        frames.append(sample.convert("RGB"))
        tick_ms = 1000 / pose["fps"]
        durations.append(10 * (round((index + 1) * tick_ms / 10) - round(index * tick_ms / 10)))
    frames[0].save(PREVIEW / "yuna_feral.gif", save_all=True, append_images=frames[1:],
                   loop=0, duration=durations, disposal=2)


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
    rig = ET.parse(EXPORT / 'yuna.scml').getroot()
    bake_heads(rig, EXPORT)
    yuna_hood.make_frames(EXPORT)
    hood_clips = yuna_hood.motions()
    yuna_claw.make_frames(EXPORT)
    claw_clips = yuna_claw.motions()
    character_anim = dc.serialize_anim_bin(hood_clips + claw_clips)
    destination = MOD / "anim" / "yuna.zip"
    common = Path(os.environ.get("ProgramFiles(x86)", "")) / "Steam/steamapps/common"
    tools = common / "Don't Starve Mod Tools/mod_tools"
    if (tools / "tools/scripts/buildanimation.py").is_file():
        symbols = compile_with_klei(tools, destination, base_anim_bin=character_anim)
    else:
        symbols, _ = dc.compile_scml_build_dir(EXPORT / "yuna.scml", EXPORT, "yuna", destination, base_anim_bin=character_anim)
    yuna_hood.render_preview(symbols, hood_clips, PREVIEW / "yuna_hood.gif")
    yuna_claw.render_preview(symbols, claw_clips, PREVIEW / "yuna_claws.gif")
    print("Compiled Yuna including hood gestures and claw swipes")
    archive = common / "Don't Starve Together/data/anim/player_monkey_run.zip"
    if archive.exists():
        render_previews(symbols, archive)


if __name__ == "__main__":
    compile_yuna()

